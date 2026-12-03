# 🔐 Vault

**Password manager per iPhone e iPad, solo locale e open source.**

Vault conserva le tue password **solo sul tuo dispositivo**, cifrate. Non si collega mai a internet, non usa librerie di terze parti e non raccoglie statistiche. Il codice è piccolo e commentato in italiano, così chiunque può controllarlo.

## Funzioni

- 🔓 Sblocco con **Face ID** (oppure Face ID + codice dell'iPhone, a scelta)
- 🗂️ Voci con nome, sito, utente, password, note
- 🖼️ Icona per ogni voce: iniziale colorata, emoji, oppure un'immagine dalle Foto
- 🔎 Ricerca
- 📋 Copia con un tocco: gli appunti si cancellano da soli dopo 30 secondi e **non** passano agli altri dispositivi Apple
- 🎲 Generatore di password (lunghezza, maiuscole, minuscole, numeri, simboli)
- 💾 Backup cifrato con una password scelta da te: esporta, importa, **verifica**
- 🙈 Nel multitasking l'app è coperta, e si richiude appena va in background

## Garanzie di privacy

| | |
|---|---|
| **Rete** | Nessuna riga di codice di rete. Niente server, niente sincronizzazione, niente analytics. |
| **Librerie** | Solo framework di Apple: SwiftUI, CryptoKit, LocalAuthentication, Security, CommonCrypto. |
| **Cifratura** | AES-256-GCM (CryptoKit). GCM verifica anche che il file non sia stato alterato. |
| **Chiave** | 256 bit casuali nel Portachiavi, `WhenUnlockedThisDeviceOnly`: non va su iCloud né nei backup dell'iPhone. Il chip di sicurezza la consegna solo dopo Face ID (`biometryCurrentSet`) o Face ID/codice (`userPresence`). |
| **File** | Salvato con `completeFileProtection`: illeggibile a iPhone bloccato. |
| **Backup** | Chiave ricavata dalla tua password con PBKDF2-HMAC-SHA256, 600.000 iterazioni e salt casuale; poi AES-256-GCM. |

### Cosa Vault *non* può proteggere

- Un iPhone con jailbreak o compromesso.
- Qualcuno che ti guarda mentre la password è mostrata sullo schermo.
- Una password del backup debole o dimenticata: **senza quella password il backup non si apre, nemmeno per te.**

## ⚠️ Non perdere i dati

- **Esporta un backup** (Impostazioni › Esporta backup cifrato) ogni volta che aggiungi password importanti, e tienilo anche sul PC.
- In modalità *Solo Face ID*, se modifichi i volti registrati iOS invalida la chiave: si risolve ripristinando il backup.
- Il backup dell'iPhone (iCloud/iTunes) **non** basta per passare a un nuovo telefono: la chiave non viene copiata, per sicurezza. Usa il backup di Vault.
- **Non eliminare l'app** per aggiornarla: installa la nuova versione sopra la vecchia.
- Firma sempre con **lo stesso ID Apple** e lo stesso strumento.

### Passare a un nuovo iPhone

1. Sul vecchio iPhone: Impostazioni › **Esporta backup cifrato** e salvalo (sul PC, in iCloud Drive o via AirDrop).
2. Sul nuovo: installa Vault › **Ripristina da un backup** › scegli il file › inserisci la password.
3. Resetta il vecchio iPhone solo dopo aver controllato che sul nuovo ci sia tutto.

## Compilare

Non serve un Mac: compila **GitHub Actions**.

1. Fai push sul branch `main` (oppure Actions › *Build IPA* › **Run workflow**).
2. Il workflow ([`.github/workflows/build.yml`](.github/workflows/build.yml)) installa [XcodeGen](https://github.com/yonaskolb/XcodeGen), genera `Vault.xcodeproj` da [`project.yml`](project.yml) e compila senza firma.
3. Alla fine, nella pagina della compilazione, sotto **Artifacts** trovi `Vault-unsigned-ipa`: scaricalo e scompatta lo zip per avere `Vault-unsigned.ipa`.

Con un Mac: `brew install xcodegen && xcodegen generate`, poi apri `Vault.xcodeproj`.

## Installare

L'`.ipa` **non è firmato**: lo firmi tu col tuo ID Apple (gratuito = la firma dura 7 giorni).

### Con AltStore (consigliato: rinnova da solo)

1. Sul PC: iTunes e iCloud **scaricati dal sito Apple** (non dal Microsoft Store) e AltServer.
2. Collega l'iPhone, in iTunes attiva *Sincronizza con questo iPhone via Wi-Fi*.
3. Icona di AltServer › tieni premuto **Shift** e clicca *Install AltStore* › scegli l'iPhone › scegli `Vault-unsigned.ipa`.
   (Oppure: copia l'`.ipa` nell'iPhone e aprilo da AltStore › My Apps › **+**.)
4. Sull'iPhone: Impostazioni › Generali › VPN e gestione dispositivi › autorizza il tuo ID Apple. Da iOS 16 attiva anche Impostazioni › Privacy e sicurezza › **Modalità sviluppatore**.
5. AltStore rinnova la firma ogni 7 giorni se il PC con AltServer è acceso e sulla stessa Wi-Fi.

### Con 3uTools

1. Toolbox › **IPA Signature** › aggiungi `Vault-unsigned.ipa` › firma con il tuo ID Apple.
2. Installa l'`.ipa` firmato dal centro download di 3uTools.
3. Autorizza lo sviluppatore come al punto 4 sopra. Ogni 7 giorni va rifirmato e reinstallato (sopra, senza eliminare l'app).

> Usa **un solo** strumento per firmare: firmare la stessa app con strumenti diversi può cambiarne l'identificativo, e l'iPhone la vede come un'app nuova e vuota.

## Struttura del codice

```
Vault/
├── App/          avvio, schermata principale, tema (Theme.swift = colori), copertura privacy
├── Model/        Entry: una voce
├── Security/     Face ID, Portachiavi, cifratura, backup
├── Storage/      VaultStore (logica) e VaultFile (file cifrato)
├── Utilities/    appunti, generatore, icone
└── Views/        tutte le schermate SwiftUI
```

## Licenza

[MIT](LICENSE). Usalo, studialo, modificalo.
