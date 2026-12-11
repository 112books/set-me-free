# Anunci per a linuxbcn.com: Set Me Free ja s'instal·la amb Homebrew

Text llest per enganxar a la pàgina del projecte (https://linuxbcn.com/projectes/setmefree/)
i a la nota de premsa/entrada del blog.

---

## Set Me Free ja s'instal·la amb Homebrew

**Set Me Free**, l'app de barra de menús per vigilar i alliberar la memòria RAM del Mac,
ara es pot instal·lar amb dues ordres:

```bash
brew tap 112books/tap
brew install --cask set-me-free
```

I per actualitzar-la quan surti una versió nova:

```bash
brew upgrade --cask set-me-free
```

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