import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../widgets/home_header.dart';
import '../widgets/greeting_section.dart';
import '../widgets/next_session_card.dart';
import '../widgets/action_plan_section.dart';
import '../widgets/recommended_mentor_card.dart';
import '../widgets/mentor_booking_sheet.dart';
import '../widgets/notifications_popover.dart';
import '../../../services/user_service.dart';
import '../../../services/action_plan_service.dart';
import '../../../services/specialist_service.dart';
import '../../../services/mentoring_service.dart';
import '../../../services/app_notification_service.dart';
import '../../../models/user_model.dart';

class HomePage extends StatefulWidget {
  final ValueChanged<int>? onNavigateToTab;

  const HomePage({super.key, this.onNavigateToTab});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  UserModel? _user;
  List<TaskItem> _tasks = [];
  int _unreadNotificationsCount = 0;
  List<NotificationItem> _notifications = [];
  bool _notificationsOpen = false;

  Mentor? _recommendedMentor;
  UpcomingSession? _session;

  Timer? _pollingTimer;
  StreamSubscription<RemoteMessage>? _fcmSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadInitialData();

    // Atualiza automaticamente quando o conselheiro aceitar/recusar ou atribuir tarefa
    _pollingTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) _loadInitialData();
    });

    _fcmSubscription = FirebaseMessaging.onMessage.listen((_) async {
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) _loadInitialData();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    _fcmSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final user = await UserService.getMe();
    if (!mounted) return;
    if (user != null) {
      setState(() => _user = user);
    }

    if (!(user?.isCounselor ?? false)) {
      _loadTasks();
    }

    _loadNotifications();
    _loadNextMentoring();
    _loadRecommendedMentor();
  }

  Future<void> _loadTasks() async {
    try {
      final plans = await ActionPlanService.getActionPlans();
      if (!mounted) return;
      setState(() {
        _tasks = plans.map((p) {
          final due = p.dueDate ?? p.deadline ?? 'Sem prazo definido';
          return TaskItem(
            id: p.id,
            title: p.title,
            dueDate: due,
            isCompleted: p.completed,
          );
        }).toList();
      });
    } catch (_) {}
  }

  Future<void> _loadNotifications() async {
    final unread = await AppNotificationService.getUnreadCount();
    final notifs = await AppNotificationService.getNotifications(size: 5);
    if (!mounted) return;
    setState(() {
      _unreadNotificationsCount = unread;
      _notifications = notifs.map((n) {
        final diff = n.createdAt != null
            ? DateTime.now().difference(n.createdAt!)
            : Duration.zero;
        String timeStr = 'Hoje';
        if (diff.inMinutes < 60) {
          timeStr = 'Há ${diff.inMinutes} min';
        } else if (diff.inHours < 24) {
          timeStr = 'Há ${diff.inHours}h';
        } else {
          timeStr = 'Há ${diff.inDays} dias';
        }

        return NotificationItem(
          id: n.id,
          title: n.title,
          message: n.message,
          time: timeStr,
          isUnread: !n.read,
        );
      }).toList();
    });
  }

  Future<void> _loadNextMentoring() async {
    final mentorings = await MentoringService.getMyMentorings();
    if (!mounted) return;

    if (mentorings.isEmpty) {
      setState(() => _session = null);
      return;
    }

    final nowBrazil = AppDateUtils.nowInBrazil();

    final upcoming = mentorings.where((m) {
      final st = m.status.toUpperCase();
      return (st == 'CONFIRMED' || st == 'REQUESTED') &&
          (m.scheduledAt == null ||
              m.scheduledAt!.isAfter(
                nowBrazil.subtract(const Duration(hours: 1)),
              ));
    }).toList();

    if (upcoming.isEmpty) {
      setState(() => _session = null);
      return;
    }

    // Ordena pela mais próxima primeiro
    upcoming.sort((a, b) {
      if (a.scheduledAt == null) return 1;
      if (b.scheduledAt == null) return -1;
      return a.scheduledAt!.compareTo(b.scheduledAt!);
    });

    final next = upcoming.first;
    setState(() {
      _session = UpcomingSession.fromMentoring(next);
    });
  }

  Future<void> _loadRecommendedMentor() async {
    final specialists = await SpecialistService.getSpecialists(size: 1);
    if (!mounted) return;

    if (specialists.isEmpty) {
      setState(() => _recommendedMentor = null);
      return;
    }

    final s = specialists.first;
    setState(() {
      _recommendedMentor = Mentor(
        id: s.id,
        name: s.user.name,
        role: s.specialty.isNotEmpty ? s.specialty : s.title,
        image: s.user.avatarUrl ?? '',
        rating: s.rating > 0
            ? s.rating.toStringAsFixed(1).replaceAll('.', ',')
            : '0,0',
        sessions: '',
        price: 'R\$ ${s.hourlyRate.toInt()}',
        available: 'Disponível',
        tags: s.specialty.isNotEmpty ? [s.specialty] : [],
        bio: s.bio,
      );
    });
  }

  int get _progressPercentage {
    if (_tasks.isEmpty) return 0;
    final completed = _tasks.where((t) => t.isCompleted).length;
    return ((completed / _tasks.length) * 100).round();
  }

  Future<void> _toggleTask(String id) async {
    setState(() {
      _tasks = _tasks
          .map((t) => t.id == id ? t.copyWith(isCompleted: !t.isCompleted) : t)
          .toList();
    });

    try {
      await ActionPlanService.toggleActionPlan(id);
    } catch (_) {
      _loadTasks();
    }
  }

  void _showCreateTaskDialog() {
    final titleController = TextEditingController();
    final deadlineController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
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
                'Nova Tarefa do Plano',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: 'O que precisa ser feito?',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: deadlineController,
                decoration: InputDecoration(
                  labelText: 'Prazo (ex: Até sexta-feira ou 2026-12-01)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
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
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;
                    Navigator.pop(ctx);
                    await ActionPlanService.createActionPlan(
                      title: title,
                      deadline: deadlineController.text.trim().isNotEmpty
                          ? deadlineController.text.trim()
                          : null,
                    );
                    _loadTasks();
                  },
                  child: const Text(
                    'Adicionar Tarefa',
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
  }

  Future<void> _toggleNotifications() async {
    final willOpen = !_notificationsOpen;
    setState(() {
      _notificationsOpen = willOpen;
      if (willOpen) {
        _unreadNotificationsCount = 0;
        _notifications = _notifications
            .map(
              (n) => NotificationItem(
                id: n.id,
                title: n.title,
                message: n.message,
                time: n.time,
                isUnread: false,
              ),
            )
            .toList();
      }
    });

    if (willOpen) {
      try {
        await AppNotificationService.markAllAsRead();
      } catch (_) {}
    }
  }

  void _closeNotifications() => setState(() => _notificationsOpen = false);

  Future<void> _handleDismissNotification(NotificationItem item) async {
    setState(() {
      _notifications.removeWhere((n) => n.id == item.id);
    });
    try {
      await AppNotificationService.markAsRead(item.id);
    } catch (_) {}
  }

  void _onEnterRoom() {
    if (_session == null) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.videocam_rounded, color: AppColors.accentGold),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Conectando à sala virtual com ${_session!.mentorName}...',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryTeal,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _user?.name ?? '';
    final displayAvatar = _user?.avatarUrl ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: HomeHeader(
        onNotificationsTap: _toggleNotifications,
        hasUnreadNotifications: _unreadNotificationsCount > 0,
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _loadInitialData,
            color: AppColors.primaryTeal,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GreetingSection(
                    userName: displayName,
                    userAvatarUrl: displayAvatar,
                    onAvatarTap: () => widget.onNavigateToTab?.call(4),
                  ),
                  if (_session != null)
                    NextSessionCard(
                      session: _session!,
                      onEnterRoom: _onEnterRoom,
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: const Text(
                        'Nenhuma sessão agendada no momento.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  const SizedBox(height: 28),
                  ActionPlanSection(
                    tasks: _tasks,
                    progressPercentage: _progressPercentage,
                    onToggleTask: _toggleTask,
                    onSeeAll: _showCreateTaskDialog,
                  ),
                  if (_recommendedMentor != null) ...[
                    const SizedBox(height: 28),
                    RecommendedMentorCard(
                      mentor: _recommendedMentor!,
                      onSelectMentor: () async {
                        await MentorBookingSheet.show(
                          context,
                          _recommendedMentor!,
                        );
                        if (mounted) _loadInitialData();
                      },
                      onExplore: () => widget.onNavigateToTab?.call(1),
                    ),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          if (_notificationsOpen)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: NotificationsPopover(
                notifications: _notifications,
                onClose: _closeNotifications,
                onDismiss: _handleDismissNotification,
              ),
            ),
        ],
      ),
    );
  }
}
