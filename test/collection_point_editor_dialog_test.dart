import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/collection_point_editor_dialog.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/epn_campus_map.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';

void main() {
  const building = '16 - Facultad de Ingeniería Eléctrica y Electrónica';
  const draft = CollectionPointDraft(
    edificioId: 16,
    nombreEdificio: 'Facultad de Ingeniería Eléctrica y Electrónica',
    edificio: building,
    piso: '2',
    aula: '203',
    principalCollectorId: 'collector-1',
    secondaryCollectorIds: ['collector-2'],
  );

  test('collection point payload keeps building and room details', () {
    expect(collectionPointPayload(draft), {
      'edificioId': 16,
      'nombreEdificio': draft.nombreEdificio,
      'edificio': building,
      'piso': '2',
      'aula': '203',
      'horariosAtencion': <Map<String, int>>[],
      'responsableRecolector': 'collector-1',
      'recolectoresSecundarios': ['collector-2'],
      'estado': 'activo',
    });
    expect(
      collectionPointPayload(draft, creating: false).containsKey('estado'),
      isFalse,
    );
    final updatePayload = collectionPointPayload(draft, creating: false);
    expect(updatePayload.containsKey('responsableRecolector'), isFalse);
    expect(updatePayload.containsKey('recolectoresSecundarios'), isFalse);
  });

  test('collection point payload includes weekly opening hours', () {
    const scheduledDraft = CollectionPointDraft(
      edificioId: 16,
      nombreEdificio: 'Facultad de Ingeniería Eléctrica y Electrónica',
      edificio: building,
      piso: '2',
      aula: '203',
      principalCollectorId: 'collector-1',
      horariosAtencion: [
        CollectionPointSchedule(
          dayOfWeek: 1,
          startTime: '07:00',
          endTime: '19:00',
        ),
      ],
    );

    expect(collectionPointPayload(scheduledDraft)['horariosAtencion'], [
      {'diaSemana': 1, 'horaInicio': '07:00', 'horaFin': '19:00'},
    ]);
  });

  test('collection point payload includes required collector count', () {
    const requiredCollectors = CollectionPointDraft(
      edificioId: 16,
      nombreEdificio: 'Facultad de Ingeniería Eléctrica y Electrónica',
      edificio: building,
      piso: '2',
      aula: '203',
      requiredCollectorCount: 1,
      principalCollectorId: 'collector-1',
    );

    expect(
      collectionPointPayload(requiredCollectors)['recolectoresRequeridos'],
      1,
    );
    expect(
      collectionPointPayload(
        requiredCollectors,
        creating: false,
      )['recolectoresRequeridos'],
      1,
    );
  });

  test(
    'collection point payload never duplicates the principal as secondary',
    () {
      const duplicatedPrincipal = CollectionPointDraft(
        edificioId: 16,
        nombreEdificio: 'Facultad de Ingeniería Eléctrica y Electrónica',
        edificio: building,
        piso: '2',
        aula: '203',
        principalCollectorId: 'collector-1',
        secondaryCollectorIds: ['collector-1', 'collector-2', 'collector-2'],
      );

      expect(
        collectionPointPayload(duplicatedPrincipal)['recolectoresSecundarios'],
        ['collector-2'],
      );
    },
  );

  test('collection point payload keeps all selected secondary collectors', () {
    const multipleSecondaries = CollectionPointDraft(
      edificioId: 16,
      nombreEdificio: 'Facultad de Ingeniería Eléctrica y Electrónica',
      edificio: building,
      piso: '2',
      aula: '203',
      principalCollectorId: 'collector-1',
      secondaryCollectorIds: ['collector-2', 'collector-3', 'collector-4'],
    );

    expect(
      collectionPointPayload(multipleSecondaries)['recolectoresSecundarios'],
      ['collector-2', 'collector-3', 'collector-4'],
    );
  });

  test('principal counts toward required campaign collectors', () {
    const principalOnly = CollectionPointDraft(
      edificioId: 16,
      nombreEdificio: 'Facultad de Ingeniería Eléctrica y Electrónica',
      edificio: building,
      piso: '2',
      aula: '203',
      principalCollectorId: 'collector-1',
    );

    expect(
      missingCampaignCollectorCount(
        requiredCollectors: 1,
        alreadyAssigned: 0,
        pendingPoints: [principalOnly],
      ),
      0,
    );
    expect(
      missingCampaignCollectorCount(
        requiredCollectors: 3,
        alreadyAssigned: 0,
        pendingPoints: [principalOnly],
      ),
      2,
    );
  });

  test(
    'campaign collector limit includes principal before allowing support',
    () {
      const principalOnly = CollectionPointDraft(
        edificioId: 16,
        nombreEdificio: 'Facultad de Ingeniería Eléctrica y Electrónica',
        edificio: building,
        piso: '2',
        aula: '203',
        principalCollectorId: 'collector-1',
      );

      expect(
        maxSecondaryCollectorsForPoint(
          requiredCollectors: 1,
          alreadyAssigned: 0,
          otherPendingPoints: const [],
        ),
        0,
      );
      expect(
        maxSecondaryCollectorsForPoint(
          requiredCollectors: 1,
          alreadyAssigned: 1,
          otherPendingPoints: const [],
        ),
        0,
      );
      expect(
        maxSecondaryCollectorsForPoint(
          requiredCollectors: 2,
          alreadyAssigned: 0,
          otherPendingPoints: const [],
        ),
        1,
      );
      expect(
        maxSecondaryCollectorsForPoint(
          requiredCollectors: 3,
          alreadyAssigned: 0,
          otherPendingPoints: [principalOnly],
        ),
        1,
      );
    },
  );

  test('principal is not double-counted when repeated among secondaries', () {
    const duplicatedPrincipal = CollectionPointDraft(
      edificioId: 16,
      nombreEdificio: 'Facultad de Ingeniería Eléctrica y Electrónica',
      edificio: building,
      piso: '2',
      aula: '203',
      principalCollectorId: 'collector-1',
      secondaryCollectorIds: ['collector-1', 'collector-2'],
    );

    expect(
      missingCampaignCollectorCount(
        requiredCollectors: 3,
        alreadyAssigned: 0,
        pendingPoints: [duplicatedPrincipal],
      ),
      1,
    );
  });

  test('duplicate point detection supports edits without false positives', () {
    const existing = CampaignCollectionPoint(
      id: 'point-1',
      campaignId: 'campaign-1',
      edificio: building,
      piso: '2',
      aula: '203',
    );

    expect(isDuplicateCollectionPoint([existing], draft), isTrue);
    expect(
      isDuplicateCollectionPoint(
        [existing],
        draft,
        excludingPointId: existing.id,
      ),
      isFalse,
    );
    expect(
      isDuplicateCollectionPoint([
        const CampaignCollectionPoint(
          id: 'point-2',
          campaignId: 'campaign-1',
          edificio: building,
          piso: '1',
          aula: '203',
        ),
      ], draft),
      isFalse,
    );
  });

  testWidgets('selection can be changed and cleared before saving', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: CollectionPointEditorDialog(existingPoints: [])),
      ),
    );
    await tester.pumpAndSettle();

    await _tapNormalizedMapPoint(tester, const Offset(.56, .39));
    await tester.pumpAndSettle();
    expect(
      find.text('Facultad de Ingeniería Eléctrica y Electrónica\nN.º 16'),
      findsOneWidget,
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('epn-campus-map')).first,
    );
    await tester.pumpAndSettle();
    await _tapNormalizedMapPoint(tester, const Offset(.58, .44));
    await tester.pumpAndSettle();
    expect(find.text('Edificio Química-Eléctrica\nN.º 17'), findsOneWidget);

    await tester.ensureVisible(find.text('Limpiar selección'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Limpiar selección'));
    await tester.pumpAndSettle();
    expect(find.text('Edificio seleccionado'), findsNothing);
    expect(
      find.text(
        'Los edificios sin contorno configurado y las áreas deportivas no se pueden seleccionar.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('classroom field accepts only numeric input', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: CollectionPointEditorDialog(existingPoints: [])),
      ),
    );
    await tester.pumpAndSettle();
    await _tapNormalizedMapPoint(tester, const Offset(.56, .39));
    await tester.pumpAndSettle();

    final classroomField = find.byType(TextFormField).first;
    await tester.ensureVisible(classroomField);
    await tester.enterText(classroomField, '20A3');

    expect(
      tester.widget<TextFormField>(classroomField).controller?.text,
      '203',
    );
  });

  testWidgets('map taps are delivered in the image coordinate space', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int? selectedNumber;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: EpnCampusMap(
              selectedBuilding: null,
              points: const [],
              onFacilityTapped: (facility) {
                selectedNumber = facility?.number;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tapNormalizedMapPoint(tester, const Offset(.56, .39));
    expect(selectedNumber, 16);
  });

  testWidgets('confirmation action is compact and says Confirmar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const point = CampaignCollectionPoint(
      id: 'point-1',
      campaignId: 'campaign-1',
      edificio: building,
      piso: '2',
      aula: '203',
      horariosAtencion: [
        CollectionPointSchedule(
          dayOfWeek: 1,
          startTime: '07:00',
          endTime: '19:00',
        ),
      ],
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CollectionPointEditorDialog(
            existingPoints: [],
            point: point,
            eligibleCollectors: const [
              AssignableCollector(
                id: 'collector-1',
                nombre: 'Recolector',
                apellido: 'Principal',
              ),
              AssignableCollector(
                id: 'collector-2',
                nombre: 'Recolector',
                apellido: 'Secundario',
              ),
            ],
            inheritedSchedule: const [
              CollectionPointSchedule(
                dayOfWeek: 1,
                startTime: '07:00',
                endTime: '19:00',
              ),
            ],
            initialPrincipalCollectorId: 'collector-1',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final secondaryCheckbox = tester.widget<CheckboxListTile>(
      find.ancestor(
        of: find.text('Recolector secundario'),
        matching: find.byType(CheckboxListTile),
      ),
    );
    expect(secondaryCheckbox.onChanged, isNull);

    final continueButton = find.widgetWithText(FilledButton, 'Continuar');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    final confirmButton = find.widgetWithText(FilledButton, 'Confirmar');
    expect(confirmButton, findsOneWidget);
    expect(tester.getSize(confirmButton).width, lessThan(160));
  });

  testWidgets('point details can be edited without collector assignments', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const point = CampaignCollectionPoint(
      id: 'point-1',
      campaignId: 'campaign-1',
      edificio: building,
      piso: '2',
      aula: '203',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CollectionPointEditorDialog(
            point: point,
            existingPoints: [],
            allowCollectorAssignment: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final continueButton = find.widgetWithText(FilledButton, 'Continuar');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Confirmar'), findsOneWidget);
  });

  testWidgets('zoom controls keep the map hit region aligned', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int? selectedNumber;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: EpnCampusMap(
              selectedBuilding: null,
              points: const [],
              onFacilityTapped: (facility) {
                selectedNumber = facility?.number;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Acercar'));
    await tester.pumpAndSettle();
    await _tapNormalizedMapPoint(tester, const Offset(.56, .39));
    expect(selectedNumber, 16);
  });

  testWidgets('changing buildings asks before discarding floor and room', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: CollectionPointEditorDialog(existingPoints: [])),
      ),
    );
    await tester.pumpAndSettle();
    await _tapNormalizedMapPoint(tester, const Offset(.56, .39));
    await tester.pumpAndSettle();

    final floorDropdown = find
        .byWidgetPredicate(
          (widget) => widget is DropdownButtonFormField<String>,
        )
        .first;
    await tester.ensureVisible(floorDropdown);
    await tester.tap(floorDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Piso 2').last);
    await tester.pumpAndSettle();

    final classroomField = find.byType(TextFormField).last;
    await tester.ensureVisible(classroomField);
    await tester.enterText(classroomField, '203');
    expect(
      tester.widget<TextFormField>(classroomField).controller!.text,
      '203',
    );
    expect(find.text('Piso 2'), findsOneWidget);
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('epn-campus-map')).first,
    );
    await tester.pumpAndSettle();

    await _tapNormalizedMapPoint(tester, const Offset(.58, .44));
    await tester.pumpAndSettle();
    expect(find.text('Descartar piso y aula'), findsOneWidget);

    await tester.tap(find.text('Conservar datos'));
    await tester.pumpAndSettle();
    expect(find.text('Descartar piso y aula'), findsNothing);
    expect(
      find.text('Facultad de Ingeniería Eléctrica y Electrónica\nN.º 16'),
      findsOneWidget,
    );
  });
}

Future<void> _tapNormalizedMapPoint(
  WidgetTester tester,
  Offset normalizedPoint,
) async {
  final map = find.byKey(const ValueKey('epn-campus-map'));
  final rect = tester.getRect(map);
  await tester.tapAt(
    Offset(
      rect.left + rect.width * normalizedPoint.dx,
      rect.top + rect.height * normalizedPoint.dy,
    ),
  );
}
