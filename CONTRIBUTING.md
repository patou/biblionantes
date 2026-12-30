# Contribuer à biblionantes

## Développement

### Prérequis

- Flutter stable 3.50.1
- Dart inclus avec Flutter
- Android Studio
- Xcode pour les builds iOS
- Java 21

### Installation

Installer les dépendances puis lancer l'application depuis Android Studio,
en sélectionnant une cible Android ou iOS.

```sh
flutter pub get
flutter run
```

Sur Android, les variantes de développement utilisent l'identifiant
`com.biblionantes.test`, tandis que les variantes release utilisent
`com.biblionantes`. Les deux applications peuvent ainsi être installées
simultanément sur le même téléphone.
La variante debug affiche un badge rouge « T » sur son icône pour la
distinguer de la release.

### Architecture réseau

Les requêtes du catalogue utilisent `extra['cardNumber']` : le numéro de carte
pour un compte, ou `null` pour les recherches publiques. `DioSessions` conserve
un client et un cookie distincts par carte, ainsi qu'une session publique.

L'intercepteur d'authentification obtient et conserve le jeton de chaque carte,
puis le renouvelle après une réponse HTTP 401 ou `INVALID_SESSION` avant de
réessayer une fois la requête lorsqu'elle peut être rejouée.

### Génération du code

Après toute modification de route ou des fichiers générés par AutoRoute,
relancer la génération :

```sh
dart run build_runner build
```

Pour supprimer les fichiers générés obsolètes :

```sh
dart run build_runner build --delete-conflicting-outputs
```

### Vérifications locales

Exécuter les contrôles utilisés par le workflow CI avant de soumettre une
modification :

```sh
dart format --set-exit-if-changed .
flutter analyze --no-fatal-infos
flutter test -r expanded
```

## Préparer une release

Les releases Android sont construites depuis GitHub Actions. Le workflow
`.github/workflows/release.yml` produit une APK, un App Bundle et une release
GitHub à partir de la version déclarée dans `pubspec.yaml`.

### 1. Vérifier la branche

Partir d'une branche à jour contenant toutes les modifications prévues pour la
release. Fusionner les pull requests sur `main` avant de lancer la release.

```sh
git switch main
git pull --ff-only
git status
```

La branche de release doit être propre : aucune modification locale ne doit
être présente.

### 2. Déterminer la nouvelle version

Mettre à jour `version` dans `pubspec.yaml` avec le format Flutter
`MAJEUR.MINEUR.CORRECTIF+BUILD` :

- incrémenter le correctif pour une correction de bugs ;
- incrémenter la mineure pour une nouvelle fonctionnalité compatible ;
- incrémenter la majeure pour une rupture compatible ;
- incrémenter toujours le numéro de build sur chaque publication.

Exemple :

```yaml
version: 1.5.1+6
```

Le numéro avant `+` devient le nom de la release GitHub. Le numéro après `+`
est utilisé comme version Android.

### 3. Mettre à jour le changelog

Ajouter une section correspondant à la nouvelle version dans `CHANGELOG.md`.
Décrire les changements utilisateur et les corrections visibles, sans
mentionner les détails internes sans intérêt pour les utilisateurs.

### 4. Valider et committer

Exécuter les mêmes vérifications que la CI :

```sh
dart format --set-exit-if-changed .
flutter analyze --no-fatal-infos
flutter test -r expanded
```

Créer ensuite un commit de préparation de release :

```sh
git add pubspec.yaml CHANGELOG.md
git diff --cached
git commit -m "chore: prepare release 1.5.1+6"
git push origin main
```

Si la release est préparée sur une branche de pull request, fusionner cette
branche dans `main` avant l'étape suivante.

### 5. Lancer le workflow

Dans GitHub, ouvrir **Actions**, puis **RELEASE**. Cliquer sur
**Run workflow**, sélectionner `main`, puis confirmer.

Le workflow doit disposer des secrets suivants :

- `KEY_PROPERTIES`
- `RELEASE_KEYSTORE`
- `GITHUB_TOKEN`

Le workflow installe les outils, vérifie le formatage, lance l'analyse et les
tests, puis construit :

- l'APK Android ;
- l'App Bundle Android ;
- la release GitHub identifiée par la version de `pubspec.yaml`.

### 6. Vérifier la release

Après exécution du workflow, vérifier :

- que tous les jobs sont verts ;
- que la release GitHub porte le bon tag ;
- que l'APK `biblionantes-<version>.apk` et l'AAB
  `biblionantes-<version>.aab` sont joints à la release ;
- que les binaires peuvent être ouverts et installés ;
- que le changelog correspond au contenu publié.

Si une vérification échoue, corriger le problème sur `main`, préparer une
nouvelle incrémentation de build, puis relancer le workflow.
