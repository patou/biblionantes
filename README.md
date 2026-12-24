# biblionantes

![icon](https://user-images.githubusercontent.com/841858/154953703-c9a067aa-fb1d-4c10-92d8-a4f33d1280e9.png)

Installation sur play store (version beta) : https://play.google.com/store/apps/details?id=com.biblionantes

Site de présentation : https://patou.github.io/biblionantes/ (sources dans le dossier `docs/`, publié par GitHub Pages)

## Bibliothèque de Nantes

Application permettant de gérer sur son mobile son compte de bibliothèque à la bibliothèque municipale de Nantes.

- Recherche de livre dans le catalogue de la bibliothèque
- Ajouter ensemble des cartes de bibliothèques de la famille
- Voir la liste des documents qui ont été emprunté et savoir quand on doit les rendre.
- Réserver des livres

![Page de recherche](./images/search.png)
![Carte de bibliothèque](./images/cartes.jpg)
![Liste des emprunts](./images/emprunt.png)
![Detail d'un ligne](./images/detail.png)

## Getting Started

Utiliser Android Studio, et lancer l'application en mode Android ou IOS.


## Developpement

Les requêtes du catalogue utilisent `extra['cardNumber']` : le numéro de carte
pour un compte, ou `null` pour les recherches publiques. `DioSessions` conserve
un client et un cookie distincts par carte, ainsi qu'une session publique.
L'intercepteur d'authentification obtient et conserve le jeton de chaque carte,
puis le renouvelle après une réponse HTTP 401 ou `INVALID_SESSION` avant de
réessayer une fois la requête lorsqu'elle peut être rejouée.

Lorsque l'on modifier une route (ajout de parametre, nouvelles routes, etc...), il faut relancer la commande suivante.

```sh
dart run build_runner build
```
