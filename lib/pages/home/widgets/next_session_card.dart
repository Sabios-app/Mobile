import 'package:flutter/material.dart';

import '../../../core/utils/date_utils.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/network_avatar.dart';
import '../../../models/mentoring_model.dart';

class UpcomingSession {
  final String title;
  final String mentorName;
  final String mentorRole;
  final String mentorImage;
  final String time;
  final String duration;
  final String dateBadge;
  final String status;
  final String? meetingLink;

  const UpcomingSession({
    required this.title,
    required this.mentorName,
    required this.mentorRole,
    required this.mentorImage,
    required this.time,
    required this.duration,
    required this.dateBadge,
    this.status = 'CONFIRMED',
    this.meetingLink,
  });

  factory UpcomingSession.fromMentoring(MentoringModel mentoring) {
    final dt = mentoring.scheduledAt;

    final timeStr = AppDateUtils.formatHour(dt, fallback: '');

    final dateBadgeStr = dt != null
        ? '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}'
        : '';

    return UpcomingSession(
      title: mentoring.title,
      mentorName: mentoring.specialist?.user.name ?? '',
      mentorRole: mentoring.specialist?.specialty ?? '',
      mentorImage: mentoring.specialist?.user.avatarUrl ?? '',
      time: timeStr,
      duration: '60 min',
      dateBadge: dateBadgeStr,
      status: mentoring.status,
      meetingLink: mentoring.meetingLink,
    );
  }

  bool get isConfirmed => status.toUpperCase() == 'CONFIRMED';

  String get statusLabel {
    switch (status.toUpperCase()) {
      case 'REQUESTED':
        return 'Solicitada';
      case 'CONFIRMED':
        return 'Confirmada';
      case 'COMPLETED':
        return 'Concluída';
      case 'CANCELED':
        return 'Cancelada';
      case 'REJECTED':
        return 'Rejeitada';
      default:
        return status;
    }
  }

  Color get statusBgColor {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        return const Color(0xFF2E7D32).withValues(alpha: 0.45);
      case 'REQUESTED':
        return AppColors.accentAmberDark.withValues(alpha: 0.45);
      case 'COMPLETED':
        return Colors.lightBlueAccent.withValues(alpha: 0.25);
      case 'CANCELED':
      case 'REJECTED':
        return Colors.redAccent.withValues(alpha: 0.35);
      default:
        return Colors.white.withValues(alpha: 0.18);
    }
  }

  Color get statusBorderColor {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        return const Color(0xFF81C784).withValues(alpha: 0.6);
      case 'REQUESTED':
        return AppColors.accentGoldLight.withValues(alpha: 0.6);
      case 'COMPLETED':
        return Colors.lightBlueAccent.withValues(alpha: 0.5);
      case 'CANCELED':
      case 'REJECTED':
        return Colors.redAccent.withValues(alpha: 0.6);
      default:
        return Colors.white.withValues(alpha: 0.25);
    }
  }
}

class NextSessionCard extends StatelessWidget {
  final UpcomingSession session;
  final VoidCallback? onEnterRoom;

  const NextSessionCard({super.key, required this.session, this.onEnterRoom});

  @override
  Widget build(BuildContext context) {
    final canEnter = session.isConfirmed && onEnterRoom != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.primaryTeal,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryTeal.withValues(alpha: 0.22),
            blurRadius: 36,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned(
              top: -48,
              right: -48,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                    width: 24,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'PRÓXIMA SESSÃO',
                                style: AppTextStyles.heroCardTag,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: session.statusBgColor,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: session.statusBorderColor,
                                ),
                              ),
                              child: Text(
                                session.statusLabel,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (session.dateBadge.isNotEmpty)
                        Text(
                          session.dateBadge,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textWhite70,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      NetworkAvatar(
                        imageUrl: session.mentorImage,
                        name: session.mentorName,
                        size: 68,
                        borderRadius: 18,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.title,
                              style: AppTextStyles.heroCardTitle,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              session.mentorRole.isNotEmpty
                                  ? 'com ${session.mentorName} • ${session.mentorRole}'
                                  : 'com ${session.mentorName}',
                              style: AppTextStyles.heroCardSubtitle,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (session.time.isNotEmpty) ...[
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              session.time,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 20),
                      ],
                      Row(
                        children: [
                          Icon(
                            Icons.videocam_outlined,
                            size: 18,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            session.duration,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: canEnter ? onEnterRoom : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentGoldButton,
                        foregroundColor: AppColors.primaryTeal,
                        disabledBackgroundColor: Colors.white.withValues(
                          alpha: 0.16,
                        ),
                        disabledForegroundColor: Colors.white.withValues(
                          alpha: 0.6,
                        ),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.videocam_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            session.isConfirmed
                                ? 'Entrar na sala'
                                : 'Aguardando confirmação',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
