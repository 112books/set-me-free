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

## Suggeriments d'edició per a la pàgina del projecte

1. Afegir l'apartat d'instal·lació amb Homebrew **abans** de l'apartat de descàrrega directa.
2. Deixar la descàrrega del zip com a alternativa ("si prefereixes no fer servir Homebrew").
3. Posar a mà el número de descàrregues quan sigui interessant: badge al README del repositori.
4. Enllaçar el tap (`github.com/112books/homebrew-tap`) perquè qui vulgui revisar la cask ho pugui fer.