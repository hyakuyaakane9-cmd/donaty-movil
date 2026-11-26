import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/admin_campaign_widgets.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/presentation/pages/campaign_detail_page.dart';
import 'package:donaty_movil/features/campaigns/presentation/widgets/campaign_card.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/repositories/donation_category_repository.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_category_usecase.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donation_categories_bloc.dart';

void main() {
  tearDown(() async => sl.reset());

  testWidgets('admin campaign edit button has a black outline', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminCampaignCard(
            campaign: const AdminCampaign(id: 'campaign-1', nombre: 'Campaña'),
            busy: false,
            onTap: () {},
            onEdit: () {},
            onToggle: (_) {},
          ),
        ),
      ),
    );

    final button = tester.widget<TextButton>(
      find.byKey(const ValueKey('admin-campaign-edit-button')),
    );
    expect(button.style!.side!.resolve({})!.color, Colors.black);
  });

  testWidgets('collector campaign card keeps details without admin controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminCampaignCard(
            campaign: AdminCampaign(
              id: 'campaign-1',
              nombre: 'Campaña asignada',
              totalDonaciones: 3,
              fechaInicio: DateTime(2026, 11, 5),
              fechaFin: DateTime(2026, 11, 8),
              horaInicio: '09:00',
              horaFin: '17:00',
            ),
            busy: false,
            showAdminActions: false,
            showDailySchedule: true,
            donationCountLabel: 'donaciones asignadas',
            singularDonationCountLabel: 'donación asignada',
            onTap: () {},
            onEdit: () {},
            onToggle: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Campaña asignada'), findsOneWidget);
    expect(find.text('3 donaciones asignadas'), findsOneWidget);
    expect(find.text('Detalles'), findsOneWidget);
    expect(find.text('Editar'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Del 05/11/2026 al 08/11/2026'), findsOneWidget);
    expect(
      find.text('Todos los días, de 09:00 a 17:00 (hora de Ecuador)'),
      findsOneWidget,
    );
  });

  testWidgets('donor campaign card hides administrative metrics', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              CampaignCard(
                campaign: _campaign(),
                isAdmin: false,
                role: 'donante',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Campaña solidaria'), findsOneWidget);
    expect(find.text('Descripción pública'), findsOneWidget);
    expect(find.text('Creada el 04/11/2026'), findsOneWidget);
    expect(find.text('Ropa asignada'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Cierre'), findsOneWidget);
    expect(
      find.text('Todos los días, de 09:00 a 17:00 (hora de Ecuador)'),
      findsOneWidget,
    );
    expect(find.text('Categoría administrativa'), findsNothing);
    expect(find.text('Meta'), findsNothing);
    expect(find.text('Recaudado'), findsNothing);
    expect(find.text('Registradas para ti'), findsNothing);
    expect(find.text('Avance de la meta'), findsNothing);
    expect(find.text('Ubicación administrativa'), findsNothing);
    expect(find.text('En curso'), findsNothing);
  });

  testWidgets('collector campaign card uses donor presentation and schedule', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              CampaignCard(
                campaign: _campaign(),
                isAdmin: false,
                role: 'recolector',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Ropa asignada'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Cierre'), findsOneWidget);
    expect(find.text('Registradas para ti'), findsNothing);
    expect(find.text('Ubicación administrativa'), findsNothing);
    expect(
      find.text('Todos los días, de 09:00 a 17:00 (hora de Ecuador)'),
      findsOneWidget,
    );
  });

  testWidgets('donor campaign detail shows the daily schedule', (tester) async {
    await sl.reset();
    sl.registerFactory<DonationCategoriesBloc>(
      () => DonationCategoriesBloc(
        GetDonationCategoriesUseCase(_FakeDonationCategoryRepository()),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CampaignDetailPage(campaign: _campaign(), role: 'donante'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Descripción pública'), findsOneWidget);
    expect(find.textContaining('Creada el 04/11/2026'), findsOneWidget);
    expect(find.textContaining('Del 01/11/2026 al 30/11/2026'), findsOneWidget);
    expect(find.text('Categorías de donación'), findsOneWidget);
    expect(find.text('Ropa'), findsOneWidget);
    expect(
      find.text('Todos los días, de 09:00 a 17:00 (hora de Ecuador)'),
      findsOneWidget,
    );
    expect(find.text('Meta de donaciones: 100'), findsNothing);
    expect(find.text('Capacidad de recolectores: 8'), findsNothing);
    expect(find.text('Puntos de recolección activos: 2'), findsNothing);
    expect(
      find.text('Punto de recolección: Ubicación administrativa'),
      findsOneWidget,
    );
    expect(find.text('Horario (America/Guayaquil): 09:00–17:00'), findsNothing);
    expect(find.text('Descripción administrativa de categoría'), findsNothing);
    expect(
      find.text('Subcategorías: Subcategoría administrativa'),
      findsNothing,
    );
    expect(find.text('Máximo por donación: 4 unidades'), findsNothing);
  });

  testWidgets(
    'active campaign is visible but donations are blocked out of hours',
    (tester) async {
      await sl.reset();
      sl.registerFactory<DonationCategoriesBloc>(
        () => DonationCategoriesBloc(
          GetDonationCategoriesUseCase(_FakeDonationCategoryRepository()),
        ),
      );
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final campaign = Campaign(
        id: 'campaign-out-of-hours',
        titulo: 'Campaña fuera de horario',
        descripcion: 'Información pública',
        estadoTexto: 'activa',
        activaFlag: true,
        diasAtencion: [tomorrow.weekday],
        horaInicio: '00:00',
        horaFin: '23:59',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: CampaignDetailPage(campaign: campaign, role: 'donante'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Información pública'), findsOneWidget);
      expect(
        find.text(
          'Fuera del horario de atención. Puedes consultar la campaña, pero no registrar donaciones hasta el próximo horario habilitado.',
        ),
        findsOneWidget,
      );
      expect(find.text('Ropa'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
    },
  );

  testWidgets('finalized campaign keeps its information and donation history', (
    tester,
  ) async {
    await sl.reset();
    sl.registerFactory<DonationCategoriesBloc>(
      () => DonationCategoriesBloc(
        GetDonationCategoriesUseCase(_FakeDonationCategoryRepository()),
      ),
    );
    final campaign = Campaign(
      id: 'campaign-finalized',
      titulo: 'Campaña finalizada',
      descripcion: 'Descripción conservada',
      estadoTexto: 'finalizada',
      activaFlag: false,
      imagenUrl: 'https://example.test/cover.jpg',
      fechaFin: DateTime.now().subtract(const Duration(days: 2)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CampaignDetailPage(campaign: campaign, role: 'donante'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Descripción conservada'), findsOneWidget);
    expect(
      find.text(
        'Esta campaña ha finalizado. Ya no se pueden registrar más donaciones.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ver mis donaciones de esta campaña'), findsOneWidget);
    expect(find.text('Categorías de donación'), findsOneWidget);
    expect(find.text('Ropa'), findsOneWidget);
  });

  testWidgets('inactive campaign remains visible and restricts new donations', (
    tester,
  ) async {
    await sl.reset();
    sl.registerFactory<DonationCategoriesBloc>(
      () => DonationCategoriesBloc(
        GetDonationCategoriesUseCase(_FakeDonationCategoryRepository()),
      ),
    );
    final campaign = Campaign(
      id: 'campaign-inactive',
      titulo: 'Campaña inactiva',
      descripcion: 'Información conservada',
      estadoTexto: 'inactiva',
      activaFlag: false,
      fechaFin: DateTime.now().add(const Duration(days: 10)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CampaignDetailPage(campaign: campaign, role: 'donante'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Información conservada'), findsOneWidget);
    expect(
      find.text(
        'Esta campaña está inactiva. No se pueden registrar más donaciones.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ver mis donaciones de esta campaña'), findsOneWidget);
    expect(find.text('Categorías de donación'), findsOneWidget);
  });

  testWidgets(
    'collector campaign detail matches donor information/categories',
    (tester) async {
      await sl.reset();
      sl.registerFactory<DonationCategoriesBloc>(
        () => DonationCategoriesBloc(
          GetDonationCategoriesUseCase(_FakeDonationCategoryRepository()),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: CampaignDetailPage(campaign: _campaign(), role: 'recolector'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Descripción pública'), findsOneWidget);
      expect(find.textContaining('Creada el 04/11/2026'), findsOneWidget);
      expect(
        find.textContaining('Del 01/11/2026 al 30/11/2026'),
        findsOneWidget,
      );
      expect(find.text('Categorías de donación'), findsOneWidget);
      expect(find.text('Ropa'), findsOneWidget);
      expect(
        find.text('Todos los días, de 09:00 a 17:00 (hora de Ecuador)'),
        findsOneWidget,
      );
      expect(find.text('Meta de donaciones: 100'), findsNothing);
      expect(find.text('Ubicación administrativa'), findsNothing);
      expect(find.text('Indicaciones privadas del formulario'), findsNothing);
      expect(
        find.text('Subcategorías: Subcategoría administrativa'),
        findsNothing,
      );
      expect(find.text('Máximo por donación: 4 unidades'), findsNothing);
    },
  );
}

Campaign _campaign() {
  return Campaign(
    id: 'campaign-1',
    titulo: 'Campaña solidaria',
    descripcion: 'Descripción pública',
    imagenUrl: '',
    categoria: 'Categoría administrativa',
    categoriasPermitidasNombres: const ['Ropa asignada'],
    ubicacion: 'Ubicación administrativa',
    horaInicio: '09:00',
    horaFin: '17:00',
    fechaInicio: DateTime(2026, 11, 1),
    fechaFin: DateTime(2026, 11, 30),
    createdAt: DateTime(2026, 11, 4),
    meta: 100,
    recaudado: 25,
    numeroRecolectores: 8,
    totalPuntosRecoleccion: 2,
    donacionesRegistradas: 12,
    activaFlag: true,
  );
}

class _FakeDonationCategoryRepository implements DonationCategoryRepository {
  @override
  Future<List<DonationCategory>> getActiveCategories({
    String? campaignId,
  }) async => const [
    DonationCategory(
      id: 'category-1',
      name: 'Ropa',
      description: 'Descripción administrativa de categoría',
      formDescription: 'Indicaciones privadas del formulario',
      subcategories: [
        DonationSubcategory(
          id: 'subcategory-1',
          name: 'Subcategoría administrativa',
        ),
      ],
      fields: [
        DonationCategoryField(
          key: 'material',
          label: 'Campo administrativo',
          type: DonationCategoryFieldType.shortText,
        ),
      ],
      maxUnitsPerDonation: 4,
    ),
  ];

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
