use strictures 2;

use DBI ();
use File::Temp qw(tempdir);
use Test::More;

use Net::Blossom::Server::Backend::Postgres::MetadataStore;
use Net::Blossom::Server::Backend::SQLite::MetadataStore;

my $dir = tempdir(CLEANUP => 1);

subtest SQLite => sub {
    check_commit_loss('Net::Blossom::Server::Backend::SQLite::MetadataStore',
        "dbi:SQLite:dbname=$dir/commit.sqlite", '', '');
};

subtest PostgreSQL => sub {
    plan skip_all => 'NET_BLOSSOM_POSTGRES_DSN is not set'
        unless $ENV{NET_BLOSSOM_POSTGRES_DSN};
    check_commit_loss('Net::Blossom::Server::Backend::Postgres::MetadataStore',
        @ENV{qw(NET_BLOSSOM_POSTGRES_DSN NET_BLOSSOM_POSTGRES_USER NET_BLOSSOM_POSTGRES_PASSWORD)});
};

done_testing;

sub check_commit_loss {
    my ($class, @credentials) = @_;
    my $reader = DBI->connect(@credentials, { RaiseError => 1, PrintError => 0, AutoCommit => 1 });
    my $table = $reader->quote_identifier("blossom_commit_loss_$$");
    $reader->do("CREATE TABLE $table (id INTEGER PRIMARY KEY)");

    for my $committed (0, 1) {
        my $name = $committed ? 'commit succeeded but acknowledgement was lost'
                              : 'connection lost before the write committed';
        subtest $name => sub {
            my $dbh = $reader->clone;
            my $store = $class->new(dbh => $dbh);
            my ($calls, $commits, $rollbacks) = (0, 0, 0);
            $dbh->{Callbacks} = {
                commit => sub {
                    my ($writer) = @_;
                    $commits++;
                    # Let the inner call reach the real driver exactly once.
                    delete $writer->{Callbacks}{commit};
                    $writer->commit if $committed;
                    $writer->disconnect;
                    die "connection lost during commit\n";
                },
                rollback => sub { $rollbacks++; return },
            };

            my $result = eval {
                $store->with_transaction(sub {
                    $calls++;
                    $dbh->do("INSERT INTO $table VALUES (?)", undef, $committed);
                    return 'success';
                });
            };
            is($@, "connection lost during commit\n", 'original commit error reaches the caller');
            is($result, undef, 'no success result');
            is($commits, 1, 'reached commit');
            is($calls, 1, 'the callback was not replayed');
            is($rollbacks, 0, 'no rollback attempted on the disconnected handle');
            is($reader->selectrow_array("SELECT count(*) FROM $table WHERE id = ?", undef, $committed),
                $committed, 'independent reader sees the actual commit outcome');

            eval { $store->with_transaction(sub { $calls++ }) };
            like($@, qr/active DBI handle/, 'disconnected handle cannot start another transaction');
            is($calls, 1, 'the next callback did not run');
        };
    }
    $reader->do("DROP TABLE $table");
}
