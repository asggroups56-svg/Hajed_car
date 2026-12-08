# Serving App Links / Universal Links on `delta-asg.com` (IIS + ASP.NET Core)

## Current live state (checked 2026-12-06)

| URL | Result |
| --- | --- |
| `https://delta-asg.com/.well-known/assetlinks.json` | `200 application/json` |
| `https://delta-asg.com/.well-known/apple-app-site-association` | `200 application/json` |
| `https://delta-asg.com/car/2531` | **`404`, empty body** |
| `https://delta-asg.com/car/` | **`404`** |
| `https://delta-asg.com/deep-links/assetlinks.json` | `404` (not used on this server) |

The car fallback page and route are missing, so users see a 404 and never reach
the app/store fallback. The live Android statement also does not contain the
fingerprint currently configured in this repository.

The live Android statement currently contains:

- `com.Hajed.car` + `D0:EB:...:B3:14:C0:5A:4C:15:4C:21`
- `com.Hajed.car` + `63:00:6F:...` (debug key)

It does **not** contain the installed package's `D7:DD:...:EF:6C:D6`
fingerprint. The repository now retains both existing fingerprints and adds
the installed package fingerprint. Confirm the latter against Play Console →
*App integrity* → *App signing key certificate* if the installed app came from
Google Play.

---

## Minimal fix for the blank `/car/<id>` page

### 1. Copy the fallback page

On the server:

```powershell
$siteRoot = 'C:\inetpub\wwwroot'          # <- the :443 site physical path
$wwwroot  = Join-Path $siteRoot 'wwwroot' # adjust if the app uses another root
$repoWeb  = 'C:\path\to\Hajed_car\web'    # <- repo checkout

New-Item -ItemType Directory -Force "$wwwroot\car" | Out-Null
Copy-Item "$repoWeb\car\index.html" "$wwwroot\car\index.html" -Force
```

`web/car/index.html` already uses the configured App Store id and Android
package. The Android store link includes `referrer=car_id=<id>` so the app can
restore the car after installation.

### 2. Route `/car/<id>` to that file

**Option A — IIS URL Rewrite (no app redeploy).** Merge
`car-route.merge.xml` into the existing `web.config`, inside
`<system.webServer><rewrite><rules>` and **before any catch-all / SPA /
Blazor fallback rule**:

```xml
<rule name="CarDetailsFallback" stopProcessing="true">
  <match url="^car/(.+)$" />
  <conditions>
    <add input="{URL}" pattern="^car/index\.html$" negate="true" />
  </conditions>
  <action type="Rewrite" url="/car/index.html" />
</rule>
```

**Option B — ASP.NET Core endpoint (most reliable).** Add to `Program.cs`,
before the Blazor/SPA fallback:

```csharp
app.MapGet("/car/{carId}", () => Results.File(
        Path.Combine(app.Environment.WebRootPath!, "car", "index.html"),
        "text/html; charset=utf-8"))
   .AllowAnonymous();
```

This keeps the public URL (`/car/2531`) unchanged and returns `200` with no
redirect, so the JavaScript in the page can read the car id and redirect to the
correct store.

### 3. Verify

```bash
curl -sSI https://delta-asg.com/car/2531
# HTTP/2 200
# content-type: text/html; charset=utf-8

curl -sS https://delta-asg.com/car/2531 | head -5
# <!DOCTYPE html> ... بن وزير للسيارات
```

If it is still 404, the physical path is wrong: confirm that
`wwwroot\car\index.html` exists in the **same** directory that IIS uses as the
site root, and that no rule above yours routes everything to the app.

---

## Deploy the complete fix

Run the deployment script on the web server (or a machine with write access to
the site's physical path). It copies the repository's asset links, AASA and
car fallback page, then merges the IIS rewrites without replacing the existing
`web.config`:

```powershell
.\deploy\iis\deploy-deep-links.ps1 `
  -SiteRoot 'C:\inetpub\wwwroot' `
  -RepoRoot 'C:\path\to\Hajed_car'
```

The `:443` site is ASP.NET Core. The script deploys the files under `wwwroot`:

```
<site root>\
├── web.config                     <- merge the rewrite rules
└── wwwroot\
    ├── .well-known\
    │   ├── assetlinks.json
    │   └── apple-app-site-association
    └── car\
        └── index.html
```

The script rewrites `/.well-known/*` to `/deep-links/*` because ASP.NET Core
may hide dot-prefixed directories. It also maps `/car` and `/car/<id>` to
`/car/index.html`, preserving the original URL so the page can read the id.

### Fingerprints

`web/.well-known/assetlinks.json` lists all three observed certificates for
the production package so existing installs remain supported:

| Key | SHA-256 |
| --- | --- |
| Existing certificate 1 | `D0:EB:87:2E:AC:AE:3C:FF:90:AF:BB:03:2D:6A:22:3E:A1:54:7D:D1:CE:52:5F:EB:B3:14:C0:5A:4C:15:4C:21` |
| Existing certificate 2 | `63:00:6F:29:99:5A:FB:BD:65:18:29:5C:9C:75:AB:AE:8A:E5:96:43:D3:57:A6:AE:79:5B:08:87:4E:48:88:08` |
| Installed package certificate | `D7:DD:8C:83:8C:E2:4F:BC:64:B7:AF:0C:F1:C6:D1:F2:DE:EB:29:11:B4:69:C3:A0:5E:9B:36:E9:B8:EF:6C:D6` |

Confirm the Play-installed app's fingerprint against Play Console → *Test and
release* → *App integrity* → *App signing key certificate*. The live server
still needs the updated repository file deployed.

After deployment, verify both the endpoints and Android domain status:

```bash
curl -sSI https://delta-asg.com/.well-known/assetlinks.json
curl -sSI "https://delta-asg.com/car/608050202?frommakeyear=2026&color_code=104"
adb shell pm verify-app-links --re-verify com.Hajed.car
adb shell pm get-app-links com.Hajed.car
```

The car URL must return `200 text/html`; Android should report
`delta-asg.com: verified`. Reinstall or re-verify the app after the server
statement is updated.

## App-side checklist

The Dart side must call `DeepLinkService.init()` exactly once, after DI:

```dart
await ServiceInitialize.initialize();
await DeepLinkService.init();
```

It was missing from `lib/main.dart` and has been restored. Without it the app
opens (the OS handles the intent) but never reads the URL, so it stays on Home.

Cold-start links wait for `SplashScreen` to call
`DeepLinkService.markNavigatorReady()`, then look up the id in the
`HomeCubit` inventory (waiting for the in-flight home request) and fall back to
`HomeRepo.fetchAllCars(...)`.

## Common pitfalls

- **Blank page** — `/car/<id>` has no route or `wwwroot/car/index.html` is
  missing. The current live server is in this state.
- **App opens on Home** — the installed build does not contain
  `DeepLinkService.init()` (old APK), or the link was rejected as malformed.
  Rebuild/reinstall and check `adb logcat | grep DeepLinkService`.
- **No auto-open, browser opens instead** — App Links not verified. Check
  `adb shell pm get-app-links com.Hajed.car` and the Google statements API.
- **Verified but wrong app** — more than one flavor installed with the same
  domain; uninstall the others or use per-flavor subdomains.
- **301/302 on `/.well-known/*`** — verification fails. The final HTTPS URL
  must return `200` with no `Location` header.
