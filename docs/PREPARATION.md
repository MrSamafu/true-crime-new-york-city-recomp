# Préparation du projet

Guide de reprise du fork. Le code d'origine vient de
[roz1077/true-crime-new-york-city-recomp](https://github.com/roz1077/true-crime-new-york-city-recomp)
(licence MIT). Point de départ du fork : version 1.0.5, commit `0c47606`.

## Ce qui marche sans le jeu

| Système | Commande |
|---|---|
| Linux (Ubuntu 24.04) | `scripts/setup-linux.sh` |
| Windows, invite « Developer Command Prompt » de Visual Studio | `cmake --preset tests`, puis `cmake --build --preset tests`, puis `ctest --test-dir out/build/tests` |

Sous Linux, le script installe les paquets, compile SDL3, l'outil qui traduit le jeu en C++ (`xbe_recomp`)
et les 13 tests. Tout va dans `build/`, que Git ignore. La commande Windows vient des préréglages du projet
d'origine et n'a pas encore été essayée sur ce fork.

## Ce qui demande votre disque Xbox

Le jeu lui-même ne peut pas être compilé sans `default.xbe`, le programme principal présent sur le disque.

1. Extrayez le contenu de votre ISO Xbox.
2. Copiez `default.xbe` et les dossiers du jeu dans le dossier de votre disque :

   | Disque | Dossier | Windows | Linux |
   |---|---|---|---|
   | Européen Fr/Es/It | `assets-pal/` | `build-pal.bat` | `scripts/setup-linux.sh game pal` |
   | Autre européen | `assets-pal-eu/` | `build-pal.bat eu` | `scripts/setup-linux.sh game pal-eu` |
   | Allemand | `assets-pal-de/` | `build-pal.bat de` | `scripts/setup-linux.sh game pal-de` |
   | Américain | `assets/` | `build.bat` | `scripts/setup-linux.sh game ntsc` |

3. Lancez la commande de votre système. Sous Windows, il faut Visual Studio 2022 avec les composants C++, Clang et
   CMake (voir le [README](../README.md#building-from-source)).

Le mode `game` du script Linux n'a pas encore été essayé avec un vrai disque.

Avec le disque Fr/Es/It, les textes et sous-titres peuvent être en français (`language = "french"` dans
`settings-pal.toml`, ou Language dans le lanceur). Les voix restent en anglais.

**Ne publiez jamais** l'ISO, les dossiers `assets*/` ou `generated/` : ils contiennent le jeu ou en sont dérivés.
Git les ignore déjà.

## Où trouver quoi

| Dossier | Contenu |
|---|---|
| `src/game/` | Corrections et ajouts propres au jeu |
| `src/common/` | Options graphiques |
| `sdk/runtime/` | Noyau Xbox, son, manettes et rendu (Direct3D 12, Vulkan) |
| `sdk/tools/recomp/` | Traduction du code Xbox en C++ |
| `platform/linux/` | Version SDL3 + Vulkan, point de départ prévu pour Android |
| `platform/host-tools/` | Compilation des outils et des tests sous Linux (ajout de ce fork) |
| `config/` | Adresses et réglages propres à chaque disque |

Le menu de débogage F9 et les outils de diagnostic sont décrits dans [DEVELOPER.md](../DEVELOPER.md).

## Android : points déjà repérés

Ces fichiers contiennent du code propre aux processeurs PC, à adapter pour ARM64 :

- `src/game/matrix_mul.cpp`, `sdk/runtime/gpu/vertex.cpp`, `sdk/runtime/gpu/render_thread.cpp` (instructions SSE)
- `sdk/runtime/cpu/dispatch.cpp` (`x86intrin.h`)
- `sdk/runtime/core/sampler.cpp` (registres x86, outil de mesure)
- `platform/linux/CMakeLists.txt` (`-march=x86-64-v2`)

La liste vient d'un essai de compilation ARM64 partiel : les fichiers qui dépendent du jeu, de SDL3 ou d'ImGui
n'ont pas pu être vérifiés.

## Récupérer les nouveautés du projet d'origine

```sh
git remote add upstream https://github.com/roz1077/true-crime-new-york-city-recomp
git fetch upstream
git merge upstream/main
```
