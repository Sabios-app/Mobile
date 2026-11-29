import 'package:flutter/material.dart';

import '../../../core/utils/date_utils.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/network_avatar.dart';
import '../../../models/mentoring_model.dart';
import '../../../services/agenda_service.dart';
import '../../../services/mentoring_service.dart';
import '../../../services/user_service.dart';
import '../../explore/views/explore_page.dart';

class AgendaPage extends StatefulWidget {
  final VoidCallback? onScheduleNew;
  final ValueChanged<int>? onNavigateToTab;

  const AgendaPage({super.key, this.onScheduleNew, this.onNavigateToTab});

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  DateTime _selectedDate = AppDateUtils.nowInBrazil();
  bool _isLoading = true;
  String? _errorMessage;
  List<MentoringModel> _mentorings = [];
  List<SpecialistAvailability> _myAvailabilities = [];
  bool _isCounselor = false;

  String? _expandedMentoringId;
  bool _isAvailabilityExpanded = false;

  final List<String> _weekDays = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  static const int _initialCalendarPage = 1000;
  late final PageController _calendarController;

  bool _isCalendarExpanded = false;
  late DateTime _displayedMonth;

  DateTime _startOfWeek(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday % 7));
  }

  DateTime _weekDate(int page, int index) {
    final initialSunday = _startOfWeek(AppDateUtils.nowInBrazil());
    return initialSunday.add(
      Duration(days: (page - _initialCalendarPage) * 7 + index),
    );
  }

  String _monthYear(DateTime date) {
    const months = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];

    return '${months[date.month - 1]} de ${date.year}';
  }

  @override
  void initState() {
    super.initState();

    final now = AppDateUtils.nowInBrazil();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _displayedMonth = DateTime(now.year, now.month);

    _calendarController = PageController(initialPage: _initialCalendarPage);

    _loadAgendaData();
  }

  @override
  void dispose() {
    _calendarController.dispose();
    super.dispose();
  }

  void _goToDate(DateTime date, {bool collapse = false}) {
    final chosen = DateTime(date.year, date.month, date.day);
    final pageDifference =
        _startOfWeek(chosen)
                .difference(_startOfWeek(AppDateUtils.nowInBrazil()))
                .inDays ~/
        7;

    setState(() {
      _selectedDate = chosen;
      _displayedMonth = DateTime(chosen.year, chosen.month);
      if (collapse) _isCalendarExpanded = false;
    });

    if (_calendarController.hasClients) {
      _calendarController.animateToPage(
        _initialCalendarPage + pageDifference,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _openCalendarPicker() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2035, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryTeal,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;
    _goToDate(picked);
  }

  void _changeDisplayedMonth(int offset) {
    final targetMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + offset,
    );

    setState(() {
      _displayedMonth = targetMonth;
    });
  }

  void _toggleCalendarExpansion() {
    setState(() {
      _isCalendarExpanded = !_isCalendarExpanded;
    });
  }

  Widget _buildCalendarWeekdayLabels() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: _weekDays.map((day) {
        return SizedBox(
          width: 38,
          child: Text(
            day,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPlaceholder,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildWeeklyCalendar() {
    return SizedBox(
      height: 48,
      child: PageView.builder(
        controller: _calendarController,
        itemBuilder: (context, page) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (index) {
              final date = _weekDate(page, index);
              final isSelected = _isSameDay(date, _selectedDate);
              final isToday = _isSameDay(date, AppDateUtils.nowInBrazil());
              final hasEvent = _mentorings.any(
                (m) => _isSameDay(m.scheduledAt, date),
              );

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() {
                    _selectedDate = date;
                    _displayedMonth = DateTime(date.year, date.month);
                  });
                },
                child: Container(
                  width: 38,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryTeal
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: !isSelected && isToday
                        ? Border.all(color: AppColors.primaryTeal, width: 1.3)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                      if (hasEvent)
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? AppColors.accentGoldLight
                                : AppColors.primaryTeal,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          );
        },
        onPageChanged: (page) {
          final midWeekDate = _weekDate(page, 3);
          setState(() {
            _displayedMonth = DateTime(midWeekDate.year, midWeekDate.month);
          });
        },
      ),
    );
  }

  Widget _buildMonthlyCalendar() {
    final firstDay = DateTime(_displayedMonth.year, _displayedMonth.month, 1);

    final daysInMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + 1,
      0,
    ).day;

    final leadingDays = firstDay.weekday % 7;
    final totalCells = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Mês anterior',
              onPressed: () => _changeDisplayedMonth(-1),
              icon: const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.primaryTeal,
              ),
            ),
            GestureDetector(
              onTap: _openCalendarPicker,
              child: Row(
                children: [
                  Text(
                    _monthYear(_displayedMonth),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.edit_calendar_rounded,
                    size: 17,
                    color: AppColors.primaryTeal,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Próximo mês',
              onPressed: () => _changeDisplayedMonth(1),
              icon: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primaryTeal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: totalCells,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 5,
            crossAxisSpacing: 4,
            childAspectRatio: 1.15,
          ),
          itemBuilder: (context, index) {
            final day = index - leadingDays + 1;

            if (day < 1 || day > daysInMonth) {
              return const SizedBox.shrink();
            }

            final date = DateTime(
              _displayedMonth.year,
              _displayedMonth.month,
              day,
            );

            final isSelected = _isSameDay(date, _selectedDate);
            final isToday = _isSameDay(date, AppDateUtils.nowInBrazil());
            final hasEvent = _mentorings.any(
              (m) => _isSameDay(m.scheduledAt, date),
            );

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _goToDate(date),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryTeal
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: !isSelected && isToday
                      ? Border.all(color: AppColors.primaryTeal, width: 1.2)
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$day',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textPrimary,
                      ),
                    ),
                    if (hasEvent)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.accentGoldLight
                              : AppColors.primaryTeal,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCalendar() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryTeal.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: _openCalendarPicker,
                child: Row(
                  children: [
                    Text(
                      _isCalendarExpanded
                          ? 'Calendário mensal'
                          : _monthYear(_displayedMonth),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primaryTeal,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _goToDate(AppDateUtils.nowInBrazil()),
                child: const Text(
                  'Hoje',
                  style: TextStyle(
                    color: AppColors.primaryTeal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildCalendarWeekdayLabels(),
          const SizedBox(height: 10),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              if (velocity > 100 && !_isCalendarExpanded) {
                _toggleCalendarExpansion();
              } else if (velocity < -100 && _isCalendarExpanded) {
                _toggleCalendarExpansion();
              }
            },
            child: Column(
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeInOut,
                  alignment: Alignment.topCenter,
                  child: _isCalendarExpanded
                      ? _buildMonthlyCalendar()
                      : _buildWeeklyCalendar(),
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isCalendarExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primaryTeal,
                      size: 21,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isCalendarExpanded
                          ? 'Deslize para cima para recolher'
                          : 'Deslize para baixo para ver o mês',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadAgendaData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await UserService.getMe();
      final isCounselor = user?.isCounselor ?? false;

      List<SpecialistAvailability> availabilities = [];
      if (isCounselor) {
        availabilities = await AgendaService.getMyAgenda();
      }
      final mentorings = await MentoringService.getMyMentorings();

      if (!mounted) return;
      setState(() {
        _isCounselor = isCounselor;
        _myAvailabilities = availabilities;
        _mentorings = mentorings;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Não foi possível carregar a agenda.';
        _isLoading = false;
      });
    }
  }

  String _weekdayToApiEnum(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'MONDAY';
      case DateTime.tuesday:
        return 'TUESDAY';
      case DateTime.wednesday:
        return 'WEDNESDAY';
      case DateTime.thursday:
        return 'THURSDAY';
      case DateTime.friday:
        return 'FRIDAY';
      case DateTime.saturday:
        return 'SATURDAY';
      case DateTime.sunday:
      default:
        return 'SUNDAY';
    }
  }

  String _formatDayOfWeek(String dayOfWeek) {
    switch (dayOfWeek.toUpperCase()) {
      case 'MONDAY':
        return 'Segunda-feira';
      case 'TUESDAY':
        return 'Terça-feira';
      case 'WEDNESDAY':
        return 'Quarta-feira';
      case 'THURSDAY':
        return 'Quinta-feira';
      case 'FRIDAY':
        return 'Sexta-feira';
      case 'SATURDAY':
        return 'Sábado';
      case 'SUNDAY':
        return 'Domingo';
      default:
        return dayOfWeek;
    }
  }

  String _formatStatus(String status) {
    switch (status.toUpperCase()) {
      case 'REQUESTED':
        return 'Solicitada';
      case 'CONFIRMED':
        return 'Confirmada';
      case 'COMPLETED':
        return 'Concluída';
      case 'CANCELED':
        return 'Cancelada';
      default:
        return status;
    }
  }

  String _formatFullDate(DateTime? dt) {
    return AppDateUtils.formatFullDateTime(dt);
  }

  bool _isSameDay(DateTime? a, DateTime b) {
    if (a == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _showAddAvailabilityDialog() {
    String selectedDay = _weekdayToApiEnum(_selectedDate.weekday);
    final startController = TextEditingController(text: '09:00');
    final endController = TextEditingController(text: '12:00');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Adicionar Horário Disponível',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedDay,
                    decoration: InputDecoration(
                      labelText: 'Dia da semana',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'MONDAY',
                        child: Text('Segunda-feira'),
                      ),
                      DropdownMenuItem(
                        value: 'TUESDAY',
                        child: Text('Terça-feira'),
                      ),
                      DropdownMenuItem(
                        value: 'WEDNESDAY',
                        child: Text('Quarta-feira'),
                      ),
                      DropdownMenuItem(
                        value: 'THURSDAY',
                        child: Text('Quinta-feira'),
                      ),
                      DropdownMenuItem(
                        value: 'FRIDAY',
                        child: Text('Sexta-feira'),
                      ),
                      DropdownMenuItem(
                        value: 'SATURDAY',
                        child: Text('Sábado'),
                      ),
                      DropdownMenuItem(value: 'SUNDAY', child: Text('Domingo')),
                    ],
                    onChanged: (val) {
                      if (val != null) setSheetState(() => selectedDay = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: startController,
                          decoration: InputDecoration(
                            labelText: 'Início (ex: 09:00)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: endController,
                          decoration: InputDecoration(
                            labelText: 'Fim (ex: 12:00)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryTeal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () async {
                        final start = startController.text.trim();
                        final end = endController.text.trim();
                        if (start.isEmpty || end.isEmpty) return;

                        Navigator.pop(ctx);
                        try {
                          await AgendaService.addAvailability(
                            dayOfWeek: selectedDay,
                            startTime: start,
                            endTime: end,
                          );
                          await _loadAgendaData();
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Erro ao salvar horário: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                      child: const Text(
                        'Salvar Disponibilidade',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildExpandedMentoringContent(
    MentoringModel m,
    String participantName,
    bool isConfirmed,
  ) {
    final specialty = m.specialist?.specialty ?? 'Orientação & Mentoria';
    final notes = (m.description != null && m.description!.trim().isNotEmpty)
        ? m.description!.trim()
        : 'Nenhuma observação adicional registrada para esta sessão.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          height: 1,
          color: Colors.white.withValues(alpha: 0.14),
        ),
        const SizedBox(height: 14),
        _buildDetailRow(
          icon: Icons.schedule_rounded,
          label: 'Data e horário',
          value: _formatFullDate(m.scheduledAt),
        ),
        const SizedBox(height: 10),
        _buildDetailRow(
          icon: Icons.workspace_premium_rounded,
          label: 'Especialidade',
          value: specialty,
        ),
        const SizedBox(height: 10),
        _buildDetailRow(
          icon: Icons.notes_rounded,
          label: 'Detalhes / Pauta',
          value: notes,
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: isConfirmed
                ? () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Conectando à sala com $participantName...',
                        ),
                        backgroundColor: AppColors.primaryTeal,
                      ),
                    );
                  }
                : null,
            icon: const Icon(Icons.videocam_rounded, size: 20),
            label: Text(
              isConfirmed ? 'Entrar na sala' : 'Aguardando confirmação',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentGoldButton,
              foregroundColor: AppColors.primaryTeal,
              disabledBackgroundColor: Colors.white.withValues(alpha: 0.16),
              disabledForegroundColor: Colors.white.withValues(alpha: 0.6),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.accentGoldLight),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 13, height: 1.35),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(color: AppColors.textWhite60),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCounselorAvailabilitySection(
    String selectedWeekdayEnum,
    List<SpecialistAvailability> filteredAvailabilities,
    List<SpecialistAvailability> availabilitiesToShow,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              filteredAvailabilities.isNotEmpty
                  ? 'HORÁRIOS (${_formatDayOfWeek(selectedWeekdayEnum).toUpperCase()})'
                  : 'HORÁRIOS CADASTRADOS',
              style: AppTextStyles.eyebrow,
            ),
            IconButton(
              icon: const Icon(Icons.add_circle, color: AppColors.primaryTeal),
              onPressed: _showAddAvailabilityDialog,
            ),
          ],
        ),
        if (availabilitiesToShow.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Center(
              child: Text(
                'Nenhum horário cadastrado. Toque no + para adicionar disponibilidade.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(
                    () => _isAvailabilityExpanded = !_isAvailabilityExpanded,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _formatDayOfWeek(
                                availabilitiesToShow.first.dayOfWeek,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${availabilitiesToShow.length} faixa(s) disponível(is)',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        Icon(
                          _isAvailabilityExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: AppColors.primaryTeal,
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOut,
                  child: !_isAvailabilityExpanded
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Column(
                            children: availabilitiesToShow.map((av) {
                              return Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.borderLight,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _formatDayOfWeek(av.dayOfWeek),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${av.startTime} às ${av.endTime}',
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed: () async {
                                        try {
                                          await AgendaService.deleteAvailability(
                                            av.id,
                                          );
                                          await _loadAgendaData();
                                        } catch (e) {
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Erro ao remover horário: $e',
                                              ),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMentoringsSection(List<MentoringModel> mentoringsToShow) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isCounselor ? 'COMPROMISSOS DO DIA' : 'MENTORIAS AGENDADAS',
          style: AppTextStyles.eyebrow,
        ),
        const SizedBox(height: 12),
        if (mentoringsToShow.isNotEmpty)
          ...mentoringsToShow.map((m) {
            final participantName = _isCounselor
                ? (m.client?.name ?? 'Cliente')
                : (m.specialist?.user.name ?? 'Especialista');
            final avatar = _isCounselor
                ? (m.client?.avatarUrl ?? '')
                : (m.specialist?.user.avatarUrl ?? '');
            final dt = m.scheduledAt;
            final hourStr = AppDateUtils.formatHour(dt);
            final isConfirmed = m.status.toUpperCase() == 'CONFIRMED';
            final isExpanded = _expandedMentoringId == m.id;

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.primaryTeal,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () {
                    setState(() {
                      _expandedMentoringId = isExpanded ? null : m.id;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            NetworkAvatar(
                              imageUrl: avatar,
                              name: participantName,
                              size: 56,
                              borderRadius: 16,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$hourStr • ${_formatStatus(m.status)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accentGoldLight,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    m.title,
                                    style: const TextStyle(
                                      fontFamily: AppTextStyles.serifFamily,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    participantName,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textWhite60,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: Colors.white70,
                            ),
                          ],
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOut,
                          child: isExpanded
                              ? _buildExpandedMentoringContent(
                                  m,
                                  participantName,
                                  isConfirmed,
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          })
        else
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Center(
              child: Text(
                _isCounselor
                    ? 'Nenhum compromisso agendado para este dia.'
                    : 'Nenhuma mentoria agendada para este dia.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedWeekdayEnum = _weekdayToApiEnum(_selectedDate.weekday);
    final filteredAvailabilities = _myAvailabilities
        .where((av) => av.dayOfWeek.toUpperCase() == selectedWeekdayEnum)
        .toList();
    final availabilitiesToShow = filteredAvailabilities.isNotEmpty
        ? filteredAvailabilities
        : _myAvailabilities;

    final dayMentorings = _mentorings
        .where((m) => _isSameDay(m.scheduledAt, _selectedDate))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadAgendaData,
          color: AppColors.primaryTeal,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AGENDA & SESSÕES',
                        style: AppTextStyles.eyebrow,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isCounselor ? 'Sua agenda' : 'Suas mentorias',
                        style: AppTextStyles.heading1,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _buildCalendar(),
              const SizedBox(height: 24),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 13,
                    ),
                  ),
                ),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryTeal,
                    ),
                  ),
                )
              else ...[
                _buildMentoringsSection(dayMentorings),
                if (_isCounselor) ...[
                  const SizedBox(height: 24),
                  _buildCounselorAvailabilitySection(
                    selectedWeekdayEnum,
                    filteredAvailabilities,
                    availabilitiesToShow,
                  ),
                ],
              ],
              if (!_isCounselor) ...[
                const SizedBox(height: 20),
                OutlinedButton(
                  onPressed: () {
                    if (widget.onScheduleNew != null) {
                      widget.onScheduleNew!();
                    } else if (widget.onNavigateToTab != null) {
                      widget.onNavigateToTab!(1); // índice da aba Explorar
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ExplorePage()),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryTeal,
                    side: const BorderSide(
                      color: AppColors.primaryTeal,
                      width: 2,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Agendar nova sessão',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
