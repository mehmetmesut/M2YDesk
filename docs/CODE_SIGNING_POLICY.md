# Code signing policy

M2YDesk is an open-source (AGPL-3.0) remote desktop and remote support client. It is a fork of
[RustDesk](https://github.com/rustdesk/rustdesk) 1.4.9, maintained in this repository
(`mehmetmesut/M2YDesk`, branch `m2ydesk`).

## Status

| Platform | Signing |
|---|---|
| Windows (`.exe`, `.msi`, bundled `.dll`) | **Not signed yet.** An application to SignPath Foundation is being prepared. |
| Windows, Microsoft Store package (M2YDesk Hızlı Destek) | Signed by Microsoft Store. |
| macOS (`.dmg`) | Signed with the maintainer's certificate; not notarized yet. |
| Android (`.apk`) | Signed with the maintainer's key. |

Once the application is approved, Windows release binaries will be signed under this statement:

> Free code signing provided by [SignPath.io](https://about.signpath.io), certificate by [SignPath Foundation](https://signpath.org).

## What is signed

- Only binaries built from the source code in this repository by the GitHub Actions workflow
  [`.github/workflows/m2y-build.yml`](../.github/workflows/m2y-build.yml). Nothing is built or signed on a developer machine.
- Every release is tagged (`vX.Y.Z`) and published under [Releases](https://github.com/mehmetmesut/M2YDesk/releases).
  The download site <https://desk.mehmetmesut.com> serves the same files; their SHA-256 digests are published in a
  signed `surum.json`.
- Each signing request is approved manually by an approver listed below.

## Team roles

| Role | Members |
|---|---|
| Authors (committers) | [Mehmet Mesut YILMAZ](https://github.com/mehmetmesut) |
| Reviewers | [Mehmet Mesut YILMAZ](https://github.com/mehmetmesut) |
| Approvers | [Mehmet Mesut YILMAZ](https://github.com/mehmetmesut) |

Changes proposed by anyone else arrive as pull requests and are reviewed by a reviewer before merging.

## Privacy policy

M2YDesk connects to the M2YDesk server (`desk.mehmetmesut.com`) that is preconfigured in the client; this is how the
remote support session is established. What is processed, why, and for how long is described in the
[privacy policy](https://desk.mehmetmesut.com/gizlilik-politikasi) and the
[KVKK notice](https://desk.mehmetmesut.com/kvkk) (Turkish). The download page asks for consent before a file can be
downloaded. Upstream behaviour is described in the [RustDesk documentation](https://rustdesk.com/docs/).

## Uninstallation

- Windows: Settings → Apps → M2YDesk → Uninstall. The portable "Hızlı Destek" build installs nothing; delete the file.
- macOS: move `M2YDesk.app` to the Trash. Linux: `sudo apt remove m2ydesk`. Android: uninstall from the launcher.

## Reporting

If you believe a signed file violates this policy, open an issue in this repository or write to the maintainer through
<https://mehmetmesut.com>.
