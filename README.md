# docs-maui-min-os-repro

The [.NET MAUI Supported platforms](https://learn.microsoft.com/dotnet/maui/supported-platforms?view=net-maui-11.0) page for .NET 11 says "iOS 12.2 or higher" and "macOS 12 or higher, using Mac Catalyst". The .NET 11 SDK refuses to build an app below iOS 15.0 or Mac Catalyst 17.0 (macOS 14).

## Repro (macOS with Xcode 27.2)

```sh
dotnet workload install ios maccatalyst --version 11.0.100.1
./run-leg.sh ios-docs-value ios/MinOs.Ios.csproj 12.2 bug 15.0
```

## Observed vs expected

| Platform | Docs say | `SupportedOSPlatformVersion` | Observed | Expected if the docs were right |
|---|---|---|---|---|
| iOS | 12.2 | 12.2 | `error : The SupportedOSPlatformVersion value '12.2' in the project file is lower than the minimum value '15.0'.` | builds |
| Mac Catalyst | macOS 12 = Catalyst 15.0 | 15.0 | `error : ... '15.0' ... lower than the minimum value '17.0'.` | builds |

At 15.0 (iOS) and 17.0 (Mac Catalyst) both projects build.

## Versions

- .NET SDK 11.0.100 (`global.json`), workload set 11.0.100.1
- Microsoft.iOS.Sdk.net11.0_27.2 and Microsoft.MacCatalyst.Sdk.net11.0_27.2, 27.2.11039
- Xcode 27.2, runner `xcode-27`
- Docs: dotnet/docs-maui `docs/supported-platforms.md` at bd80c5ef71 (2026-09-16), `>=net-maui-11.0` moniker, lines 44-45 and 56

## Cases

[`repro.yml`](.github/workflows/repro.yml) builds two minimal apps (no MAUI package needed: the SDK check is in the iOS and Mac Catalyst packs). It is green only when all four cases behave as listed. A case that did not run counts as a failure, and the job summary has a table of expected against observed.

| Case | Version | Must |
|---|---|---|
| `ios-docs-value` (bug) | 12.2 | fail with exactly one error, the minimum-value message naming 15.0 |
| `ios-sdk-minimum` (control) | 15.0 | build with no errors |
| `maccatalyst-docs-value` (bug) | 15.0 | fail with exactly one error, the minimum-value message naming 17.0 |
| `maccatalyst-sdk-minimum` (control) | 17.0 | build with no errors |

The control cases use the same project and command; only `SupportedOSPlatformVersion` differs.

There is no fix case: the fix is a docs edit.

CI: [run 47405281141](https://github.com/TheCodeTraveler/docs-maui-min-os-repro/actions/runs/47405281141)

Upstream issue: [dotnet/docs-maui#3665](https://github.com/dotnet/docs-maui/issues/3665)

## Root cause and recommended fix

dotnet/macios sets `DOTNET_MIN_IOS_SDK_VERSION=15.0` and `DOTNET_MIN_MACCATALYST_SDK_VERSION=17.0` (macOS 14.0) for .NET 11. These become `MinSupportedOSPlatformVersion`, and the build fails below them ("The SupportedOSPlatformVersion value '12.2' in the project file is lower than the minimum value '15.0'."). dotnet/maui 11.0.10 uses the same values (`Directory.Build.targets` lines 43 and 51). The docs' `>=net-maui-11.0` moniker only had Android changed to 24.

Edit `docs/supported-platforms.md` for `>=net-maui-11.0`: "iOS 15 or higher", and "macOS 14 or higher, using Mac Catalyst" in both lists.

In dotnet/docs-maui#2813, the page was said to list the actual minimum (then iOS 12.2), not the template default (15.0). For .NET 11 the actual minimum is iOS 15.0 and Mac Catalyst 17.0, because the SDK rejects lower values.
