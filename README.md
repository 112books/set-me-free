# Set Me Free — Allibera'm!

![Descàrregues](https://img.shields.io/github/downloads/112books/set-me-free/total)

<img src="docs/icon.png" width="128" align="right" alt="Icona de Set Me Free: un xip amb ales">

![Panell de Set Me Free](docs/setmefree-panell.png)

App de barra de menús per a macOS que mostra l'estat de la memòria RAM, et diu quins programes en gasten més i et permet **tancar-los** o **purgar la memòria** amb un clic. Està pensada per a Macs amb poca RAM (per exemple, un M1 de 8 GB).

Més informació i captures: **https://linuxbcn.com/projectes/setmefree/**

## Què fa

- **Pressió de memòria** (normal / avís / crítica) amb color a la icona de la barra: blanc o negre segons el mode, taronja en avís i vermell en crítica.
- **Percentatge d'ús** al costat de la icona.
- **Desglossament** com el del Monitor d'Activitat: memòria de l'app, wired, comprimida, memòria cau i swap.
- **Qui consumeix més:** els 8 programes que gasten més. Agrupa els processos auxiliars (per exemple, totes les pestanyes de Chrome surten com a "Google Chrome").
- **Tancar un programa** des del panell, sempre amb confirmació i de la mateixa manera que amb Cmd+Q.
- **Purgar la memòria** (`/usr/sbin/purge`) amb un clic, sense haver d'esperar cap anàlisi.

## Seguretat

- No força mai el tancament de res (no fa `kill` ni `forceTerminate`). Si un programa té canvis sense desar, te'ls demanarà com sempre.
- No es poden tancar processos del sistema ni el Finder.
- `purge` només buida la memòria cau de fitxers. No toca la memòria de cap programa en marxa.
- No envia dades enlloc i no fa servir cap dependència externa.

## Requisits

- macOS 14 o posterior. El binari publicat és **arm64** (Apple Silicon); en un Mac Intel, compila'l tu.
- Per compilar: Swift 6 (n'hi ha prou amb les Command Line Tools: `xcode-select --install`).

## Instal·lació amb Homebrew

Una sola ordre (el nom complet fa que Homebrew refiï només d'aquesta cask):

```bash
brew install --cask 112books/tap/set-me-free
```

Si ja tenies l'app instal·lada a mà, Homebrew no la sobreescriurà: tanca-la, esborra `/Applications/SetMeFree.app` i torna-ho a provar.

O bé, si prefereixes fer el tap primer:

```bash
brew tap 112books/tap
brew trust --cask 112books/tap/set-me-free   # Homebrew 6+ no carrega taps de tercers sense permís
brew install --cask set-me-free
```

Actualitzar: `brew upgrade --cask set-me-free`

Desinstal·lar: `brew uninstall --zap --cask set-me-free`

L'app està signada "ad hoc", sense certificat d'Apple, així que macOS la bloqueja el primer cop que s'obre (també si l'instal·les amb Homebrew). Ho pots resoldre de dues maneres:

- Executa `xattr -dr com.apple.quarantine /Applications/SetMeFree.app`, o bé
- Ves a **Configuració del Sistema → Privadesa i seguretat → Obrir igualment**.

## Instal·lació des del codi

```bash
git clone https://github.com/112books/set-me-free.git set-me-free
cd set-me-free
./scripts/bundle.sh
cp -R build/SetMeFree.app /Applications/
open /Applications/SetMeFree.app
```

La icona apareixerà a la barra de menús superior. L'app no té icona al Dock.

### Si macOS bloqueja l'app

L'app està signada "ad hoc", sense certificat d'Apple. Si la descarregues ja compilada en lloc de compilar-la tu, macOS pot dir que no la pot obrir. Tens dues opcions:

- Ves a **Configuració del Sistema → Privadesa i seguretat → Obrir igualment**, o bé
- Executa: `xattr -dr com.apple.quarantine /Applications/SetMeFree.app`

## Purgar sense contrasenya (opcional)

Per defecte, cada purga demana la contrasenya o Touch ID. Si no vols que te la demani cada vegada:

```bash
./scripts/install-sudoers.sh   # crea /etc/sudoers.d/setmefree, només per a /usr/sbin/purge
```

## Desinstal·lació

```bash
./scripts/uninstall.sh
```

O bé a mà:
1. Clica la icona → **Surt**.
2. Esborra `/Applications/SetMeFree.app`.
3. Si havies instal·lat la regla opcional: `sudo rm /etc/sudoers.d/setmefree`.

L'app no deixa cap altre fitxer al sistema.

## Descàrrega directa

A la pàgina de [Releases](https://github.com/112books/set-me-free/releases) hi ha l'app ja compilada (`SetMeFree-x.y.z.zip`). Descomprimeix-la amb el Finder o amb `ditto -x -k` (no amb `unzip`, que trencaria la signatura de l'app). Vegeu "Si macOS bloqueja l'app" més amunt.

## Publicar una versió

```bash
./scripts/release.sh                     # compila, empaqueta net i verifica la signatura
gh release create v0.2.2 build/SetMeFree-0.2.2.zip --title "Set Me Free 0.2.2" --notes-file docs/RELEASE_NOTES.md
./scripts/publish-tap.sh                 # fixa version+sha256 al tap i el publica
```

El tap viu a `dist/homebrew-tap/` i es publica com a `112books/homebrew-tap`. Un GitHub Action diari l'actualitza sol quan surt una versió nova.

## Desenvolupament

```bash
swift build && .build/debug/SetMeFree --dump   # mostra les estadístiques a la terminal, sense interfície
```

L'especificació i les fases són a [`CLAUDE.md`](CLAUDE.md).

## Crèdits

Fet per [LinuxBCN](https://linuxbcn.com). Les lectures de memòria s'han fet tenint com a referència [Stats](https://github.com/exelban/stats) (MIT).
