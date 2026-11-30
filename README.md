# Gesture Window

Natív macOS menüsor-alkalmazás trackpadgesztusokhoz, ablakrendezéshez és a trackpad széléről indítható beállításokhoz. SwiftUI adja a beállítások felületét, AppKit kezeli a menüsort és az előnézeteket. A gesztusfelismerés önálló, tesztelhető Swift-modul.

[![Buy me a coffee ($5)](https://img.shields.io/badge/Buy%20me%20a%20coffee-$5-FF8406?style=for-the-badge&logo=buymeacoffee&logoColor=white)](https://paypal.me/laszlofarkas78/5USD)
[![Buy me a beer ($8)](https://img.shields.io/badge/Buy%20me%20a%20beer-$8-D48E27?style=for-the-badge&logo=beer&logoColor=white)](https://paypal.me/laszlofarkas78/8USD)

## Telepítés

1. Töltsd le az Apple Siliconra készült ZIP-et a [legfrissebb GitHub-kiadásból](https://github.com/laszlo-farkas/gesture-window/releases/latest).
2. Csomagold ki, és húzd a **Gesture Window.app** fájlt az Alkalmazások mappába.
3. Indítsd el az appot, és kövesd az üdvözlőképernyő lépéseit az Accessibility engedély beállításához.

A csomag macOS 14 vagy újabb rendszert igényel. Developer ID-val van aláírva, és az Apple notarizálta.

## Indítás és build

macOS 14 vagy újabb rendszer kell. A Liquid Glass megjelenés macOS 26-tól érhető el. A mellékelt helyi build Apple siliconra készült.

```sh
swift test
./Scripts/build-app.sh --local
open "dist/local/Gesture Window.app"
```

A buildhez Swift 6 és az Xcode parancssori eszközei szükségesek. A `Package.swift` Xcode-ban is megnyitható. A `--local` fejlesztői buildet készít, alapból ad hoc aláírással.

### Notarizált kiadás

A kiadáshoz telepített **Developer ID Application** tanúsítvány és hozzá tartozó privát kulcs kell. Alapértelmezésben a build a csapat meglévő `aterm-notary` Keychain-profilját használja az Apple-hitelesítéshez.

A szokásos buildparancs automatikusan aláír, beküld, megvárja az Apple döntését, csatolja a jegyet és Gatekeeperrel ellenőrzi a kiadásra kész csomagot.

```sh
./Scripts/build-app.sh
```

Másik Macen meglévő profilt a `NOTARY_PROFILE` változóval választhatsz ki. Ha új profilra van szükség, a parancs interaktívan kéri az Apple-fiókot és az alkalmazásspecifikus jelszót.

```sh
xcrun notarytool store-credentials GestureWindow --team-id CNC5873L5X
NOTARY_PROFILE=GestureWindow ./Scripts/build-app.sh
```

Siker esetén az eredmény a `dist/Gesture Window.app` és a terjeszthető `dist/GestureWindow.zip`. A kiadási csomag csak sikeres notarizáció és ellenőrzés után cserélődik le. Ha több Developer ID Application tanúsítvány van a Keychainben, add meg a megfelelőt a `SIGNING_IDENTITY` változóban.

### Kiadás GitHub Actionsből

A [Release workflow](.github/workflows/release.yml) a `vX.Y.Z` címkék feltöltésekor fut. A címke verziója egyezzen a `Scripts/Info.plist` fájlban lévő `CFBundleShortVersionString` értékkel. A workflow tesztel, aláír és notarizál, majd közzéteszi az Apple Silicon ZIP-et és az SHA-256 ellenőrzőösszeget. A `main` ágról kézzel indított workflow letölthető buildet állít elő az Actions futás oldalán.

A GitHub `release` környezet `SIGNING_IDENTITY` változója a Developer ID tanúsítvány SHA-1 ujjlenyomata. A környezet titkai `APPLE_CERTIFICATE_BASE64`, `APPLE_CERTIFICATE_PASSWORD`, `APPLE_DEVELOPER_TEAM_ID`, `APPLE_ID` és `APPLE_APP_SPECIFIC_PASSWORD`. Az importált tanúsítványhoz a runner ideiglenes Keychaint használ.

Első indításkor a Welcome végigvezet az Accessibility engedélyen, egy próbaswipe-on és az opcionális belépéskori indításon. Ha a trackpad induláskor hiányzik, leáll az adatfolyam, vagy érintés közben megszakad az adatküldés, az app automatikusan újrapróbálkozik. A Health check kézi újracsatlakozást is kínál. A képernyőképhez a macOS Screen & System Audio Recording engedélyt kérhet. A görgetés gesztus közbeni szűréséhez működő eseményszűrő kell. Az élcsúszka közben a mutató szabadon mozgatható. A billentyűeseményeket és az ablakok egérrel húzását az app passzívan figyeli. Ha ezt a rendszer megtagadja, a Health check az Input Monitoring javítására mutat.

## Alapgesztusok

| Gesztus | Művelet |
| --- | --- |
| Három ujj fel vagy le | Hangerő fel vagy le, natív médiagomb-eseménnyel |
| Három ujj balra vagy jobbra | A mutató alatti ablak a megfelelő félre kerül |
| Háromujjas koppintás | A mutató alatti ablak maximalizálása a menüsor és a Dock között |
| Négyujjas koppintás | Kijelöléses képernyőkép. A Space ablakot választ, az Esc megszakítja |
| Ötujjas koppintás | A fő kijelző teljes képernyőképe |

A Gestures lapon a 3–5 ujjas koppintások és négyirányú swipe-ok egyenként átállíthatók és kikapcsolhatók. A Screenshots lapon az Asztalra mentett PNG és a vágólap között választhatsz, a zárhang külön kapcsolható.

Az ablakszélre húzás felez, a felső él maximalizál, a sarkok negyedelnek. A színezett előnézet mutatja a célhelyet. Ha az alkalmazás korlátozza a méretet, az ablak a megengedett méretben igazodik a kiválasztott oldalhoz. A korábbi méret akkor áll vissza, ha az ablakot kihúzod az illesztésből, és egy szabad helyen engeded el. Mindkét trackpadél gyárilag ki van kapcsolva. Az élcsúszkát külön állíthatod hangerőre vagy beépített kijelzőfényerőre. Az érzékelési szélesség, az érzékenység, a gyorsítás és az irány élenként állítható. A Trackpad Preview lapon az app pontokkal jelzi az aktív érintéseket, a felismerés eredményét pedig művelet végrehajtása nélkül mutatja.

## Universal Control

A Gesture Window a helyben csatlakozó trackpad nyers érintésadataiból ismeri fel az ujjakat és a trackpad szélét. A Universal Control a billentyűzetet és a mutatóvezérlést osztja meg. Az Apple dokumentációja nem ír le a vezérelt Macen elérhető nyers, ujjonkénti érintésfolyamot. A Trackpad Preview-ban ellenőrizhető, hogy melyik Mac kap nyers érintéseket. Ha a vezérelt Mac előnézetében a megosztott trackpad érintései nem jelennek meg, azon a Macen ezekből a mozdulatokból nem indítható egyedi gesztus vagy élcsúszka. A közvetlenül ahhoz a Machez csatlakoztatott trackpad adatait a helyi Gesture Window fel tudja dolgozni.

## Továbbfejlesztés

- `Sources/GestureCore` tartalmazza a kötéseket és a gesztusfelismerést. A `Tests/GestureCoreTests` teszteli a küszöbértékekhez és kézmozdulatokhoz kapcsolódó viselkedést.
- `Sources/TrackpadBridge` dinamikusan tölti be a macOS globális nyers érintésadat- és fényerő-interfészeit. Fix kapacitású puffert használ a nyers bemenethez. Ezek az Apple nem dokumentált API-jai, így macOS-frissítés után a hardveres működést újra ellenőrizni kell.
- `Sources/GestureWindow` kezeli a natív felületet, a beállításokat, az Accessibility-alapú ablakvezérlést, az eseményszűrést, a hangerőt és a képernyőképeket.
- A `"./dist/Gesture Window.app/Contents/MacOS/GestureWindow" --diagnostics` jelentése külön mutatja a megnyitott trackpadkapcsolatot, az Accessibility- és az eseményszűrési állapotot. A szintetikus tesztek mellett a fizikai gesztusokat és a rendszerakciókat az adott Macen kell kipróbálni.

## Saját kiadási szolgáltatások

A helyi build önállóan fut. Az update feed a Settings → Updates felületen adható meg, illetve csomagoláskor megadható a `GW_UPDATE_FEED` változóval. A szerver HTTPS-en szolgálja ki például a következőt.

```json
{"version":"0.2.0","url":"https://example.com/GestureWindow-0.2.0.zip"}
```

A **Check Now** azonnal lekérdezi a feedet. Az automatikus ellenőrzés alapból ki van kapcsolva. Bekapcsolva a sikeres lekérések legalább egy napra vannak egymástól. Újabb verzió esetén az app megjeleníti a letöltési linket.

A licenckliens opcionálisan a `GW_LICENSE_URL` buildváltozóval kapcsolható egy saját HTTPS-végponthoz. A POST kérés kulcsot és egy helyben generált telepítési azonosító SHA-256 hashét küldi `{"key":"…","installation":"…"}` formában, a válasz `{"valid":true}` vagy `{"valid":false}`. Az elfogadott kulcsot a Keychain tárolja. Az ellenőrzés nagyjából hetente ismétlődik. Hálózati hiba esetén a helyi funkciók elérhetők maradnak. A klienshez a fizetést, a kulcskibocsátást és a szervert saját szolgáltatásként kell hozzákapcsolni. Nincs analitika vagy hibajelentés-feltöltés. A nyers érintésadat csak a helyi feldolgozáshoz kell, és nem kerül lemezre vagy hálózatra.

## Támogatás

Az opcionális PayPal-támogatás a kiadások, az aláírás és a macOS-kompatibilitás fenntartását segíti. Ugyanezek a gombok az appban a **Settings → Support** lapon érhetők el.

## Licenc

A Gesture Window forráskódját és a GitHub-kiadásban elérhető buildet a [BSD 3-Clause licenc](LICENSE) szerint terjesztjük.
