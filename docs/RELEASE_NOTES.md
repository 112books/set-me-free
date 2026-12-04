## Set Me Free 0.2.1

App de barra de menús per veure i alliberar la memòria RAM del Mac.

**Instal·lació:** descarrega `SetMeFree-0.2.1.zip`, descomprimeix-lo i mou `SetMeFree.app` a `/Applications`.
L'app no està signada amb un certificat d'Apple. El primer cop, ves a **Configuració del Sistema → Privadesa i seguretat → Obrir igualment**, o executa:

```
xattr -dr com.apple.quarantine /Applications/SetMeFree.app
```

Més informació: https://linuxbcn.com/projectes/setmefree/
