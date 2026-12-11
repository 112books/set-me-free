## Set Me Free 0.2.2

App de barra de menús per veure i alliberar la memòria RAM del Mac.

**Novetats**

- **Instal·lació amb Homebrew:**
  ```bash
  brew tap 112books/tap
  brew install --cask set-me-free
  ```
  A partir d'ara les actualitzacions es fan amb `brew upgrade --cask set-me-free`.
- **Correcció d'empaquetament:** el zip de les versions anteriors contenia fitxers `._*`
  (atributs estesos). En descomprimir-lo amb `unzip`, aquests fitxers quedaven dins del
  bundle i invalidaven la signatura, de manera que l'app no arrencava en Macs Apple Silicon.
  Ara el zip es genera net i `release.sh` ho verifica abans de publicar.

**Instal·lació manual:** descarrega `SetMeFree-0.2.2.zip`, descomprimeix-lo amb el Finder (o
`ditto -x -k`) i mou `SetMeFree.app` a `/Applications`.

L'app no està signada amb un certificat d'Apple. El primer cop, ves a **Configuració del Sistema → Privadesa i seguretat → Obrir igualment**, o executa:

```
xattr -dr com.apple.quarantine /Applications/SetMeFree.app
```

Més informació: https://linuxbcn.com/projectes/setmefree/
