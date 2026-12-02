import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../data/models/alerta_item_model.dart';
import '../utils/date_helper.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._init();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _inicializado = false;

  NotificationService._init();

  Future<void> inicializar() async {
    if (_inicializado) return;

    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);

      await _plugin.initialize(initSettings);

      final androidPlugin =
          _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();

      _inicializado = true;
    } catch (e) {
      debugPrint('Aviso ao inicializar notificações: $e');
    }
  }

  /// Reagenda alertas locais para os marcos de 30, 15 e 7 dias antes de cada vencimento.
  Future<void> sincronizarAlertas(List<AlertaItemModel> alertas) async {
    if (!_inicializado) {
      await inicializar();
    }

    try {
      await _plugin.cancelAll();

      const marcosDias = [30, 15, 7];
      const androidDetails = AndroidNotificationDetails(
        'frotas_vencimentos_channel',
        'Vencimentos da Frota',
        channelDescription: 'Alertas de CNH, toxicológico, vistoria, tacógrafo e tributos',
        importance: Importance.high,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);

      final agora = tz.TZDateTime.now(tz.local);

      for (final alerta in alertas) {
        final vencDate = DateTime.tryParse(alerta.dataVencimento);
        if (vencDate == null) continue;

        for (final marco in marcosDias) {
          final disparo = tz.TZDateTime(
            tz.local,
            vencDate.year,
            vencDate.month,
            vencDate.day - marco,
            8,
            0,
          );

          if (disparo.isAfter(agora)) {
            final notifId = '${alerta.id}_$marco'.hashCode.abs() % 2147483647;
            await _plugin.zonedSchedule(
              notifId,
              'Vencimento em $marco dias: ${alerta.titulo}',
              'Prazo final: ${DateHelper.isoParaBr(alerta.dataVencimento)}',
              disparo,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Aviso ao agendar notificações: $e');
    }
  }
}
