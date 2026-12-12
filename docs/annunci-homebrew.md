# Anunci per a linuxbcn.com: Set Me Free ja s'instal·la amb Homebrew

Text llest per enganxar a la pàgina del projecte (https://linuxbcn.com/projectes/setmefree/)
i a la nota de premsa/entrada del blog.

---

## Set Me Free ja s'instal·la amb Homebrew

**Set Me Free**, l'app de barra de menús per vigilar i alliberar la memòria RAM del Mac,
ara es pot instal·lar amb una sola ordre:

```bash
brew install --cask 112books/tap/set-me-free
```

I per actualitzar-la quan surti una versió nova:

```bash
brew upgrade --cask set-me-free
```

Si prefereixes separar els passos (o ja tens el tap), l'equivalent és:

```bash
brew tap 112books/tap
brew trust --cask 112books/tap/set-me-free
brew install --cask set-me-free
```

### Per què cal el `brew trust`

Des de Homebrew 6.0.0, les casks dels taps de tercers són codi Ruby que Homebrew no carrega
si no li ho dius explícitament. És una mesura de seguretat de Homebrew, no pas de l'app:
`brew trust` només autoritza carregar la recepta d'instal·lació (i es pot revocar amb
`brew untrust --cask 112books/tap/set-me-free`). Si escrius el nom complet de la cask,
Homebrew només refia d'aquella cask i no de la resta del tap.

A partir d'ara no cal descarregar zip ni arrossegar res a `/Applications`. El tap és el
repositori [112books/homebrew-tap](https://github.com/112books/homebrew-tap) i s'actualitza
sol poques hores després de cada versió nova.

### Una nota sobre la signatura

Set Me Free és programari lliure (MIT) fet des de LinuxBCN, sense certificat d'Apple. Com que
l'app està signada "ad hoc", macOS la bloqueja el primer cop que s'obre. Es resol un sol cop:

```bash
xattr -dr com.apple.quarantine /Applications/SetMeFree.app
```

o bé amb **Configuració del Sistema → Privadesa i seguretat → Obrir igualment**.

### Què fa

- Mostra la **pressió de memòria** (normal, avís, crítica) i el percentatge d'ús a la barra.
- Desglossa la memòria com el Monitor d'Activitat: app, wired, comprimida, cau i swap.
- Ensenya **quins 8 programes gasten més RAM**, amb els processos auxiliars agrupats.
- Permet **tancar un programa** amb confirmació, com amb Cmd+Q, i **purgar la memòria** amb un clic.
- No fa servir `kill` mai, no envia dades enlloc i no té dependències externes.

Requisits: macOS 14 o posterior, Apple Silicon (el binari publicat és arm64). En Intel, es pot
compilar des del codi.

---

---

## Correcció per a la pàgina del projecte (CA i EN)

La pàgina diu `brew tap 112books/tap` + `brew install --cask set-me-free`. Amb Homebrew 6+ això
falla amb `Error: Refusing to load cask 112books/tap/set-me-free from untrusted tap`. Cal
canviar-ho per l'ordre única amb el nom complet (Homebrew demana confirmació del `trust` i
instal·la), o afegir el `brew trust`.

### CA — bloc de Homebrew

```
La manera més fàcil — Homebrew: l'app és instal·lable amb Homebrew des del nostre tap
(112books/homebrew-tap), amb una sola ordre:

    brew install --cask 112books/tap/set-me-free

Homebrew et preguntarà si vols confiar en aquesta cask (respondre «y»): des de Homebrew 6
les casks de taps de tercers no es carreguen sense permís explícit. Només autoritza aquesta
cask, no la resta del tap.

I per actualitzar-la quan surti una versió nova:

    brew upgrade --cask set-me-free

El nom complet és important: brew install --cask set-me-free tot sol no la troba, perquè no
és al catàleg central de Homebrew. El tap s'actualitza poques hores després de cada versió.

L'app queda a /Applications. Com que està signada ad hoc (sense certificat d'Apple), macOS la
bloqueja el primer cop; es resol un sol cop amb:

    xattr -dr com.apple.quarantine /Applications/SetMeFree.app

o bé amb Configuració del Sistema → Privadesa i seguretat → Obrir igualment.
```

### EN — Homebrew block

```
The easy way — Homebrew: the app is installable with Homebrew from our tap
(112books/homebrew-tap), in a single command:

    brew install --cask 112books/tap/set-me-free

Homebrew will ask whether to trust this cask (answer "y"): since Homebrew 6, casks from
third-party taps are not loaded without explicit permission. This only authorises this one
cask, not the whole tap.

And to update it when a new version comes out:

    brew upgrade --cask set-me-free

The fully qualified name matters: brew install --cask set-me-free on its own won't find it,
because it isn't in Homebrew's central catalogue. The tap is updated a few hours after each
release.

The app lands in /Applications. As it is signed ad hoc (no Apple certificate), macOS blocks
it the first time; it's a one-off fix with:

    xattr -dr com.apple.quarantine /Applications/SetMeFree.app

or System Settings → Privacy & Security → Open Anyway.
```

### També a la secció «Com desinstal·lar-la»

Si s'ha instal·lat amb Homebrew, l'ordre és `brew uninstall --zap --cask set-me-free`
(`--zap` esborra també les preferències). Les instruccions de compilació (`./scripts/uninstall.sh`)
només s'apliquen a qui l'ha instal·lada des del codi. I si es vol revocar la confiança del tap:
`brew untrust --cask 112books/tap/set-me-free`.

## Suggeriments d'edició per a la pàgina del projecte

1. Afegir l'apartat d'instal·lació amb Homebrew **abans** de l'apartat de descàrrega directa.
2. Deixar la descàrrega del zip com a alternativa ("si prefereixes no fer servir Homebrew").
3. Posar a mà el número de descàrregues quan sigui interessant: badge al README del repositori.
4. Enllaçar el tap (`github.com/112books/homebrew-tap`) perquè qui vulgui revisar la cask ho pugui fer.