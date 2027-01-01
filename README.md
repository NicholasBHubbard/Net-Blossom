# Net::Blossom

Perl implementation of the Blossom protocol:
<https://github.com/hzrd149/blossom>.

This repo contains multiple CPAN distributions:

- `dist/Net-Blossom`: shared protocol objects and the client library.
- `dist/Net-Blossom-Server`: server-side support and storage backend contracts.
- `dist/Net-Blossom-Server-Backend-SQLite`: SQLite storage backend.
- `dist/Net-Blossom-Server-Backend-Postgres`: Postgres storage backend.
- `dist/Net-Blossom-Server-Backend-Filesystem`: filesystem blob storage backend.
- `dist/Net-Blossom-Server-Backend-S3`: S3-compatible blob storage backend.

## Contributing

Do not hesitate to open an [issue](https://github.com/NicholasBHubbard/Net-Blossom/issues) or [pull request](https://github.com/NicholasBHubbard/Net-Blossom/pulls)!

### SQL compatibility with Net::Nostr

The [compatibility workflow](.github/workflows/nostr.yml) runs on pull requests
to `main` and pushes to `main`. It tests this checkout against Net::Nostr’s
`main` branch using shared SQLite and PostgreSQL handles. The job logs both
commit IDs so you can reproduce a failure.

To run the suite locally, check out Net::Nostr next to Net::Blossom and
install the [test dependencies for both projects](https://github.com/NicholasBHubbard/Net-Nostr/tree/main/maint/compat).
If you use the installation commands from the [Blossom workflow](.github/workflows/nostr.yml),
run them from this repository’s root and replace `./nostr/` with `../Net-Nostr/`.

Use a disposable PostgreSQL database. Run the following from this repository’s
root. The absolute path keeps dependencies installed with `--local-lib local`
available when the runner changes directories.

```sh
export PERL5LIB="$PWD/local/lib/perl5${PERL5LIB:+:$PERL5LIB}"
export NOSTR_TEST_PG_DSN='dbi:Pg:dbname=postgres'
../Net-Nostr/maint/compat/run.sh .
```

## AI Usage

This code was developed in part with AI tooling such as Claude Code and Codex.

## License

This repository is licensed under the GNU General Public License version 3.
