A simpler direnv action.

## Pinning direnv

By default, the action resolves the latest direnv release to a specific tag.
To select a release explicitly, supply its tag:

```yaml
- uses: jrobsonchase/direnv-action@<full-commit-sha>
  with:
    version: v2.38.2
```

The installer uses `gh release verify`, `gh release download`, and
`gh release verify-asset` against that same tag. It verifies GitHub's signed
release attestation and checks that the downloaded binary matches it before
installation or execution. Verification failures stop the action; releases
without valid release attestations are not supported.

No manually supplied checksums are needed. Attestations establish that a binary
belongs to the published release, not that its source or build is trustworthy.
Self-hosted runners need an authenticated GitHub CLI with support for these
commands; the action supplies the workflow token through `GH_TOKEN`.

This action allows and executes the checked-out `.envrc`. Only use it with
trusted repository contents; do not combine an untrusted checkout with secrets,
write credentials, or a privileged runner.
