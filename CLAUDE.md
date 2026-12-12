# Set Me Free — app de barra de menús per vigilar i alliberar RAM a macOS

> Aquest fitxer és l'especificació completa. Qualsevol agent (Claude, DeepSeek, etc.) ha de poder implementar l'app només amb aquest document. Segueix les fases en ordre, i no passis a la següent fins que es compleixin tots els criteris d'acceptació de l'actual. Marca cada casella `[x]` quan la tasca estigui feta.

## 1. Context

- Màquina: MacBook M1, 8 GB de RAM, macOS 27. Swift 6.4 amb Command Line Tools. **No hi ha Xcode**: tot es compila amb `swift build`.
- Problema: quan la RAM s'esgota, el Mac va molt lent. Ara es fa servir Cleaner One, que triga massa perquè fa una anàlisi completa abans de deixar alliberar memòria.
- Objectiu: una app pròpia a la barra de menús, amb un panell que permeti:
  1. Veure l'estat de la RAM (pressió, ús, memòria cau, swap).
  2. Veure els programes que consumeixen més i tancar-los des del mateix panell.
  3. Purgar la RAM amb un botó.
- Decisió presa: fer l'app nosaltres. Fem servir **Stats** només com a referència de codi (vegeu §4).

## 2. Requisit innegociable: seguretat

L'app **mai** pot fer perdre informació ni matar processos en marxa.

- **Prohibit:** `kill`, `kill -9`, `SIGKILL`, `SIGTERM` enviat a mà, `NSRunningApplication.forceTerminate()`, `killall`, `pkill`.
- **Tancar una app:** només `NSRunningApplication.terminate()` (equival a Cmd+Q), i sempre **després d'una confirmació de l'usuari**. L'app que es tanca pot mostrar "Vols desar els canvis?" o negar-se a tancar. Això és correcte i s'ha de respectar.
- **Només es poden tancar apps amb interfície** (`activationPolicy == .regular`) que pertanyin a l'usuari actual. No es poden tancar daemons, processos del sistema, l'app Finder, ni la mateixa Set Me Free.
- `purge` és segur: només buida la memòria cau de disc (pàgines netes de fitxers, que es poden tornar a llegir del disc). No toca la memòria de cap procés.
- No escriure res a `/etc`, ni demanar `sudo` o la contrasenya, sense l'aprovació explícita de l'usuari.

## 3. Realitat tècnica (llegir abans de programar)

1. Que macOS mostri poca RAM "lliure" és normal, perquè omple la RAM sobrant amb memòria cau de fitxers.
2. **L'indicador principal és la pressió de memòria** (normal / avís / crítica), més l'ús de swap i de memòria comprimida.
3. `purge` buida la memòria cau. Ajuda una mica quan la pressió és groga, però l'efecte dura poc.
4. La solució real quan la pressió és alta és **tancar el que consumeix**. Per això la llista de processos és la part més valuosa de l'app.

## 4. Reaprofitar codi existent

| Projecte | Llicència | Què en traiem |
|---|---|---|
| **Stats** — https://github.com/exelban/stats | MIT | Referència per llegir la RAM amb `host_statistics64` i per llistar els processos que més consumeixen. Mirar `Modules/RAM/readers.swift` (o un fitxer equivalent, si l'estructura del repositori ha canviat). |
| SwiftBar | MIT | No l'usem. |

Regles:
- Llegir el codi de Stats per entendre els càlculs, i escriure el nostre **més simple**. Stats és molt gran i no se n'ha de copiar l'arquitectura.
- Si es copia algun bloc literal de Stats, cal afegir al capdamunt del fitxer: `// Adapted from Stats (https://github.com/exelban/stats), MIT License, Copyright (c) Serhiy Mytrovtsiy`.
- Cap dependència SwiftPM externa.

## 5. Arquitectura

- Swift 6, SwiftUI, `MenuBarExtra` amb `.menuBarExtraStyle(.window)` (un panell, no un menú de text).
- Plataforma mínima: macOS 14.
- `LSUIElement = true`, perquè l'app no tingui icona al Dock.
- Bundle ID: `local.setmefree`.

```
set-me-free/
├── CLAUDE.md
├── Package.swift
├── Sources/SetMeFree/
│   ├── SetMeFreeApp.swift        # @main, MenuBarExtra, etiqueta de la barra
│   ├── Model/
│   │   ├── MemoryStats.swift     # struct amb tots els valors en bytes
│   │   └── AppUsage.swift        # struct: nom, icona, bytes, pid, bundleURL
│   ├── Services/
│   │   ├── MemoryReader.swift    # host_statistics64 + sysctl
│   │   ├── ProcessReader.swift   # proc_listallpids + proc_pid_rusage, agrupat per app
│   │   ├── Purger.swift          # executa /usr/sbin/purge
│   │   └── AppTerminator.swift   # confirmació + terminate()
│   ├── MemoryMonitor.swift       # @MainActor @Observable, timer, estat publicat
│   └── Views/
│       ├── PanelView.swift
│       ├── PressureBadge.swift
│       ├── UsageBar.swift
│       └── AppRow.swift
├── Resources/Info.plist
└── scripts/
    ├── bundle.sh                 # build release + crear .app + signatura ad hoc
    └── install-sudoers.sh        # OPCIONAL, Fase 5
```

## 6. Especificació tècnica detallada

### 6.1 Package.swift

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SetMeFree",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "SetMeFree", path: "Sources/SetMeFree")
    ]
)
```

### 6.2 Resources/Info.plist

Claus obligatòries:

| Clau | Valor |
|---|---|
| `CFBundleIdentifier` | `local.setmefree` |
| `CFBundleName` | `Set Me Free` |
| `CFBundleExecutable` | `SetMeFree` |
| `CFBundlePackageType` | `APPL` |
| `CFBundleShortVersionString` | `0.1.0` |
| `LSMinimumSystemVersion` | `14.0` |
| `LSUIElement` | `true` |

### 6.3 scripts/bundle.sh

```bash
#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
APP=build/SetMeFree.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/SetMeFree "$APP/Contents/MacOS/"
cp Resources/Info.plist "$APP/Contents/"
codesign --force --sign - "$APP"
echo "OK: $APP"
```

### 6.4 MemoryReader — lectura de la RAM

```swift
import Darwin

struct MemoryStats: Sendable {
    var total: UInt64        // hw.memsize
    var free: UInt64
    var appMemory: UInt64    // internal - purgeable
    var wired: UInt64
    var compressed: UInt64   // compressor_page_count
    var cached: UInt64       // external + purgeable (fitxers en memòria cau)
    var swapUsed: UInt64
    var pressure: Pressure
    var used: UInt64 { appMemory + wired + compressed }   // = "Memòria utilitzada" del Monitor d'Activitat
}

enum Pressure: Int32, Sendable { case normal = 1, warning = 2, critical = 4 }
```

Lectura de les estadístiques de VM:

```swift
func readVM() -> vm_statistics64? {
    var stats = vm_statistics64()
    var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
    let kr = withUnsafeMutablePointer(to: &stats) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
        }
    }
    return kr == KERN_SUCCESS ? stats : nil
}
```

- Mida de pàgina: `UInt64(getpagesize())` (16384 a l'M1). **No** facis servir `vm_kernel_page_size`: és una variable global mutable i Swift 6 dona un error de concurrència.
- Totes les comptes de pàgines s'han de multiplicar per la mida de pàgina.
- Correspondència dels camps:
  - `free = free_count - speculative_count`
  - `appMemory = internal_page_count - purgeable_count`
  - `wired = wire_count`
  - `compressed = compressor_page_count`
  - `cached = external_page_count + purgeable_count`
- RAM total: `sysctlbyname("hw.memsize", &value, &size, nil, 0)` amb `value: UInt64`.
- Swap: `var sw = xsw_usage(); var size = MemoryLayout<xsw_usage>.size; sysctlbyname("vm.swapusage", &sw, &size, nil, 0)` → `sw.xsu_used`.
- Pressió: `sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0)` amb `level: Int32`. Si retorna un valor desconegut, s'ha de tractar com a `.normal`.

### 6.5 ProcessReader — qui consumeix més

```swift
func footprint(of pid: pid_t) -> UInt64? {
    var info = rusage_info_v4()
    let r = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
            proc_pid_rusage(pid, RUSAGE_INFO_V4, $0)
        }
    }
    return r == 0 ? info.ri_phys_footprint : nil   // nil = no tenim permís (processos de root): ignorar
}
```

Algorisme:
1. `proc_listallpids(nil, 0)` per saber quants processos hi ha. Reservar el doble d'espai i tornar a cridar la funció per obtenir els PID.
2. Per a cada PID: obtenir el `footprint`. Si és `nil`, saltar el procés.
3. Obtenir la ruta de l'executable amb `proc_pidpath(pid, &buf, UInt32(MAXPATHLEN * 4))`.
4. **Agrupar per app:** buscar a la ruta el **primer** component que acaba en `.app/`. Per exemple, `/Applications/Google Chrome.app/Contents/Frameworks/.../Google Chrome Helper (Renderer).app/...` s'agrupa a `/Applications/Google Chrome.app`. Sumar els footprints de tot el grup.
5. Els processos sense `.app` a la ruta s'agrupen pel seu nom (`proc_name`) i es marquen com a `closable = false`.
6. Relacionar cada grup amb una app oberta: `NSWorkspace.shared.runningApplications`, comparant `bundleURL?.path` amb la ruta `.app` del grup. Si coincideix i `activationPolicy == .regular`, el grup té `closable = true`, i se n'agafa l'`icon` i el `localizedName`.
7. Excloure del botó de tancar (`closable = false`): `Bundle.main.bundleIdentifier` (l'app mateixa) i `com.apple.finder`.
8. Ordenar de més a menys consum i retornar-ne els 8 primers.
9. Executar-ho fora del fil principal (`Task.detached`), perquè pot trigar uns 50 ms.

### 6.6 MemoryMonitor

- `@MainActor @Observable final class MemoryMonitor`, amb les propietats `stats: MemoryStats?`, `topApps: [AppUsage]`, `isPurging: Bool` i `lastResult: String?`.
- El timer de les estadístiques s'executa cada 2 s. La llista de processos només s'actualitza quan el panell és visible (`onAppear` / `onDisappear`), també cada 2 s.
- Objectiu de consum de la mateixa app: menys de 30 MB de RAM i menys d'un 1 % de CPU en repòs.

### 6.7 Purger

Fase 3 (per defecte, sense instal·lar res):

```swift
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
p.arguments = ["-e", "do shell script \"/usr/sbin/purge\" with administrator privileges"]
try p.run(); p.waitUntilExit()   // executar-ho en un Task.detached, no al fil principal
```

- Si l'usuari cancel·la el diàleg de contrasenya, l'estat de sortida no és 0. En aquest cas cal mostrar "Cancel·lat" i no fer res més.
- Abans i després de purgar, llegir `MemoryStats` i mostrar `Alliberats X,X GB`, calculat com la diferència de `free`. Si el valor és negatiu o 0, mostrar "Res a alliberar".
- Si la pressió és `.normal` i `cached` és inferior a 500 MB, el botó mostra "La memòria està bé", però continua actiu.
- Mentre purga: `isPurging = true`, el botó queda desactivat i es mostra un `ProgressView` petit.

Fase 5 (opcional, sense contrasenya): `scripts/install-sudoers.sh` crea `/etc/sudoers.d/setmefree` amb aquest contingut:

```
<usuari> ALL=(root) NOPASSWD: /usr/sbin/purge
```

L'script obté `<usuari>` amb `id -un`, escriu el fitxer a un fitxer temporal, el valida amb `visudo -cf`, el copia amb `sudo install -m 0440 -o root -g wheel` i l'elimina si la validació falla. L'usuari ha d'executar l'script a mà; l'app no l'executa mai. A continuació, `Purger` prova primer `/usr/bin/sudo -n /usr/sbin/purge`, i si falla torna al mètode amb `osascript`.

### 6.8 AppTerminator

```swift
@MainActor
func confirmAndQuit(_ app: NSRunningApplication) {
    NSApp.activate(ignoringOtherApps: true)
    let alert = NSAlert()
    alert.messageText = "Tancar \(app.localizedName ?? "l'app")?"
    alert.informativeText = "Es tancarà com amb Cmd+Q. Si hi ha canvis sense desar, l'app te'ls demanarà."
    alert.addButton(withTitle: "Tanca")
    alert.addButton(withTitle: "Cancel·la")
    guard alert.runModal() == .alertFirstButtonReturn else { return }
    _ = app.terminate()   // MAI forceTerminate()
}
```

- Si després de 5 s l'app continua oberta (`isTerminated == false`), no s'ha de fer res més. Com a molt, mostrar a la fila el text "Esperant que es tanqui…".

### 6.9 Interfície

**Etiqueta de la barra de menús:** el símbol SF `memorychip` acolorit segons la pressió (verd, taronja o vermell), seguit del percentatge d'ús (`used / total`), per exemple `62%`.

**Panell** (amplada de 320 pt):

```
┌──────────────────────────────────┐
│ Pressió: ● Normal                │
│ ███████████░░░░░  5,1 / 8,0 GB   │
│ App 3,2 · Wired 1,1 · Compr. 0,8 │
│ Cau 1,9 GB · Swap 0,4 GB         │
├──────────────────────────────────┤
│ [ 🧹 Purga la memòria ]          │
│ Alliberats 1,2 GB                │
├──────────────────────────────────┤
│ Qui consumeix més                │
│ [ic] Google Chrome   1,8 GB  [✕] │
│ [ic] Slack           0,6 GB  [✕] │
│ [ic] Code            0,5 GB  [✕] │
│      WindowServer    0,3 GB      │
├──────────────────────────────────┤
│ Monitor d'Activitat     Surt     │
└──────────────────────────────────┘
```

- Mides en GB amb un decimal i coma decimal: `ByteCountFormatter` amb `countStyle = .memory`, o bé un format propi.
- El botó [✕] només apareix quan `closable == true`, i crida `confirmAndQuit`.
- "Monitor d'Activitat": `NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))`.
- "Surt": `NSApp.terminate(nil)`.
- Tots els textos de la interfície en català.

## 7. Fases i criteris d'acceptació

### Fase 1 — Esquelet
- [x] `Package.swift`, `Info.plist`, `bundle.sh` i `SetMeFreeApp.swift` amb un `MenuBarExtra` que mostri el text "Hola".
- **Acceptació:** `./scripts/bundle.sh && open build/SetMeFree.app` mostra una icona a la barra de menús, cap icona al Dock, i el panell s'obre en fer-hi clic.

### Fase 2 — Estat de la RAM
- [x] `MemoryStats`, `MemoryReader`, `MemoryMonitor`, `UsageBar`, `PressureBadge` i l'etiqueta de la barra amb el percentatge. Verificat amb `vm_stat` el 2026-12-04: wired, comprimida, memòria cau, memòria de l'app i swap coincideixen a menys de l'1 %.
- **Acceptació:** compara amb el Monitor d'Activitat (pestanya Memòria) i amb `vm_stat`. "Memòria utilitzada", "Memòria de l'app", "Wired", "Comprimida", "Fitxers en memòria cau" i "Swap usada" han de coincidir amb un marge de ±5 %. La pressió ha de coincidir amb `memory_pressure -Q`.

### Fase 3 — Purgar
- [x] `Purger` amb `osascript`, missatge d'abans/després i estat de càrrega. Codi fet; **pendent la prova manual de l'usuari**, perquè demana la contrasenya. Ja prova primer `sudo -n`, és a dir, la Fase 5 ja hi està preparada.
- **Acceptació:** demana la contrasenya o Touch ID, purga i mostra el missatge "Alliberats X GB". Si es cancel·la el diàleg, mostra "Cancel·lat" i l'app no es penja. La interfície no es bloqueja mentre purga.

### Fase 4 — Qui consumeix més i tancar
- [x] `ProcessReader`, `AppUsage`, `AppRow` i `AppTerminator`. Codi fet; **pendent la prova manual de l'usuari** amb TextEdit amb canvis sense desar.
- **Acceptació:** obre Chrome amb diverses pestanyes. Ha d'aparèixer com **una sola fila**, amb la suma dels helpers, i el valor ha d'estar a ±10 % del del Monitor d'Activitat. El botó [✕] demana confirmació. Amb un document de TextEdit sense desar, tancar TextEdit des del panell ha de fer que TextEdit pregunti si es volen desar els canvis. Els processos del sistema (WindowServer, kernel_task, etc.) no tenen botó [✕].

### Fase 5 — Comoditat
- [x] "Obrir en iniciar sessió" amb un toggle al panell, fent servir `SMAppService.mainApp.register()` / `unregister()`.
- [x] Notificació opcional quan la pressió passa a `.warning` o `.critical`: `UserNotifications`, com a màxim una cada 10 minuts.
- [x] `scripts/install-sudoers.sh` i el mètode amb `sudo -n` al `Purger`.
- **Acceptació:** després de reiniciar la sessió, l'app arrenca sola. Amb la regla de sudoers instal·lada, purgar no demana la contrasenya.

### Fase 6 — Polir
- [x] Icona "xip amb ales" dibuixada en codi (`Views/IconArt.swift`): a la barra de menús és una plantilla que segueix el mode clar o fosc, i es torna taronja o vermella segons la pressió. `bundle.sh` genera `AppIcon.icns` amb `--render-icon` + `iconutil`.
- [ ] Revisar el mode fosc del panell i copiar a `/Applications` amb `cp -R build/SetMeFree.app /Applications/`.
- **Acceptació:** l'app consumeix menys de 30 MB de RAM i menys d'un 1 % de CPU en repòs (comprovar-ho al Monitor d'Activitat).

### Fase 7 — Distribució amb Homebrew
- [x] `dist/homebrew-tap/` amb la cask `set-me-free`, `livecheck`, workflow de lint i workflow d'autobump diari.
- [x] `scripts/publish-tap.sh`: fixa `version` + `sha256` al cask a partir de l'última release i publica el tap `112books/homebrew-tap`. Rebutja un zip que no passi la verificació (vegeu §9).
- [x] `scripts/release.sh` empaqueta sense fitxers `._*` i verifica la signatura de l'app descomprimida amb `unzip`.
- [x] Versió 0.2.2 publicada el 2026-12-11 i tap `112books/homebrew-tap` creat (cask a 0.2.2, sha256 `b1610ea6…`; asset verificat amb `unzip` + `codesign --verify --strict`).
- [x] **Instal·lació provada el 2026-12-12**: `brew install --cask 112books/tap/set-me-free` → `🍺 set-me-free was successfully installed!`; `/opt/homebrew/Caskroom/set-me-free/0.2.2` apunta a `/Applications/SetMeFree.app`, versió 0.2.2, `codesign -v --strict` sense errors i sense atribut de quarantena després del `xattr`.
- **Acceptació:** `brew install --cask 112books/tap/set-me-free` instal·la l'app i arrenca després del `xattr` (comprovat); `brew upgrade --cask set-me-free` no ha de fer res mentre la cask i la release coincideixin.
- **Comptador de descàrregues**: cada descàrrega d'asset compta. `publish-tap.sh` en fa 1 per release (per calcular el `sha256`) i l'autobump diari en feia 1 al dia; ara l'autobump surt abans de baixar res si el tag de la release ja coincideix amb la `version` de la cask. Per llegir el número, resta 1 per release publicada.
- **Nota:** entrar a `homebrew/cask` (l'oficial, sense tap) no és possible ara mateix: exigeix notabilitat (90 forks/watchers o 225 stars per a autosubmissió) i que l'app passi els checks de Gatekeeper, és a dir, notarització amb un compte d'Apple Developer de pagament.

## 8. Ordres útils

```bash
swift build                    # build de debug ràpid
./scripts/bundle.sh            # build de release + build/SetMeFree.app
open build/SetMeFree.app
pkill -x SetMeFree             # NOMÉS per tancar la nostra app durant el desenvolupament
memory_pressure -Q             # pressió actual
vm_stat                        # comptadors de pàgines
sysctl vm.swapusage
./scripts/release.sh           # compila, empaqueta net (sense ._*) i verifica la signatura
./scripts/publish-tap.sh       # actualitza i publica el tap 112books/homebrew-tap
```

## 9. Errors habituals que cal evitar

- **Les macros de SwiftUI (`@State`, `@Entry`, `@Previewable`…) NO funcionen**: només hi ha Command Line Tools i el plugin `SwiftUIMacros` no hi és. Cal fer servir `MemoryMonitor.shared` i propietats `let`. `@Observable` (del mòdul Observation) sí que funciona.
- Depuració sense interfície: `swift build && .build/debug/SetMeFree --dump` mostra les estadístiques i els programes que més consumeixen.
- Els helpers XPC (per exemple `com.apple.WebKit.WebContent`) s'atribueixen a la seva app amb `responsibility_get_pid_responsible_for_pid`, que es busca amb `dlsym`. **Només** es fa amb els `.xpc`: si es fes amb tot, el terminal absorbiria tots els processos que s'hi executen.
- Intèrprets (node, python…): el nom surt dels arguments (`KERN_PROCARGS2`), per exemple `node · @deepseek-ai/dsh`. Els binaris amb nom de versió (`2.1.336`) prenen el nom de la carpeta (`claude`).
- El login item (`SMAppService`) i les notificacions només funcionen des d'un `.app` (`Preferences.isBundled`). Per provar-los, cal instal·lar l'app a `/Applications`.
- Release: `./scripts/release.sh` genera `build/SetMeFree-<versió>.zip` i mostra l'ordre `gh release create`.
- **El zip de release no pot tenir fitxers `._*`**: Homebrew descomprimeix les casks amb `/usr/bin/unzip`, que els materialitza dins del bundle i trenca la signatura ad hoc (`a sealed resource is missing or invalid`); en Apple Silicon l'app llavors no arrenca. Per això `release.sh` fa servir `ditto -c -k --keepParent --norsrc --noextattr --noacl --noqtn` i després verifica amb `unzip` + `codesign --verify --strict`.
- Homebrew 7 ja **no** té l'opció `--no-quarantine`: per obrir una app no notaritzada cal `xattr -dr com.apple.quarantine` o **Obrir igualment** a Configuració del Sistema.
- **Homebrew 6+ exigeix confiança explícita per als taps de tercers**: `brew tap X` sol no basta; `brew install --cask set-me-free` falla amb `Refusing to load cask … from untrusted tap`. Tres solucions: `brew trust --cask 112books/tap/set-me-free` (recomanada), `brew trust --tap 112books/tap`, o instal·lar amb el nom complet `brew install --cask 112books/tap/set-me-free`, que només refia d'aquella cask i és el que posem a la web. La confiança es desa a `~/.homebrew/trust.json` i es revoca amb `brew untrust --cask 112books/tap/set-me-free`.
- **DSL de cask (Homebrew 7)**: `depends_on macos: "≥ :sonoma"` dona `Warning: Calling string comparison format for depends_on macos: is deprecated!`; la forma bona és `depends_on macos: :sonoma` (símbol = versió mínima). Igualment, `url ..., verified:` està desaprovat.
- Homebrew **no sobreescriu** una app que no ha instal·lat ell: si ja hi ha `/Applications/SetMeFree.app` d'una còpia manual, `brew install --cask` falla amb `It seems there is already an App at ...`. Cal tancar l'app i esborrar el bundle abans.
- Pendent: reduir el consum de RAM de l'app (ara uns 70 MB; l'objectiu és menys de 30 MB).

- Swift 6 amb concurrència estricta: les variables globals de C (`vm_kernel_page_size`, etc.) donen error. Fes servir `getpagesize()`.
- `proc_pid_rusage` falla per als processos de root. És normal: s'ignoren.
- No cridar `NSRunningApplication` ni `NSAlert` fora del `@MainActor`.
- `MenuBarExtra` amb `.window`: per mostrar un `NSAlert`, primer cal fer `NSApp.activate(ignoringOtherApps: true)`, o l'alerta queda amagada.
- No fer servir `Process` per a `purge` des del fil principal, perquè es bloquejaria la interfície.
- No afegir cap dependència externa.

## 10. Regles per a l'agent

- Les respostes a l'usuari i els textos de la interfície, en català. El codi, els identificadors i els comentaris del codi, en anglès.
- Complir sempre la §2 (Seguretat). En cas de dubte, no tancar res.
- No executar `sudo`, no instal·lar res a `/etc` i no modificar res fora d'aquest directori sense permís explícit.
- Abans de marcar una fase com a feta, comprovar-ne els criteris d'acceptació i informar dels números obtinguts.
- Canvis petits i verificables: compilar (`swift build`) després de cada fitxer nou.
