import 'package:auto_route/auto_route.dart';
import 'package:biblionantes/router.dart';
import 'package:material_ui/material_ui.dart';

/// This is the stateful widget that the main application instantiates.
@RoutePage()
class AppPage extends StatelessWidget {
  const AppPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AutoTabsScaffold(
      routes: const [SearchTab(), LoansTab(), ReservationTab(), AccountTab()],
      bottomNavigationBuilder: (_, tabsRouter) {
        return BottomNavigationBar(
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.search),
              label: 'Recherche',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.import_contacts),
              label: 'Livres empruntés',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.date_range),
              label: 'Reservations',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.card_membership),
              label: 'Mes cartes',
            ),
          ],
          currentIndex: tabsRouter.activeIndex,
          onTap: tabsRouter.setActiveIndex,
          selectedItemColor: Colors.blue,
          unselectedItemColor: Colors.black,
        );
      },
    );
  }
}
