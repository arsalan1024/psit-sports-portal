// lib/features/facilities/presentation/pages/facility_detail_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/models/models.dart';
import '../../../../core/services/facility_service.dart';
import '../../../../core/theme/app_theme.dart';

final _facilityDetailProvider =
    StreamProvider.family<FacilityModel?, String>((ref, id) {
  return FacilityService().facilityStream(id);
});

class FacilityDetailPage extends ConsumerWidget {
  final String facilityId;
  const FacilityDetailPage({super.key, required this.facilityId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final facilityAsync = ref.watch(_facilityDetailProvider(facilityId));

    return facilityAsync.when(
      data: (facility) {
        if (facility == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Facility')),
            body: const Center(child: Text('Facility not found')),
          );
        }
        return _FacilityDetailContent(facility: facility);
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _FacilityDetailContent extends StatelessWidget {
  final FacilityModel facility;
  const _FacilityDetailContent({required this.facility});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            title: Text(facility.name),
            flexibleSpace: FlexibleSpaceBar(
              background: CachedNetworkImage(
                imageUrl: facility.imageUrl,
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                    Colors.black.withOpacity(0.35), BlendMode.darken),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: facility.isAvailable
                              ? AppTheme.successColor.withOpacity(0.15)
                              : AppTheme.errorColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: facility.isAvailable
                                    ? AppTheme.successColor
                                    : AppTheme.errorColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              facility.isAvailable
                                  ? 'Available'
                                  : 'Unavailable',
                              style: TextStyle(
                                color: facility.isAvailable
                                    ? AppTheme.successColor
                                    : AppTheme.errorColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          facility.isIndoor ? '🏠 Indoor' : '🌿 Outdoor',
                          style: const TextStyle(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(facility.typeLabel,
                      style: TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(
                    facility.name,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(facility.location,
                          style: TextStyle(color: Colors.grey.shade600)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  // Key Info
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _InfoTile(
                          icon: Icons.people_outline,
                          label: 'Capacity',
                          value: '${facility.capacity} players'),
                      _InfoTile(
                          icon: Icons.access_time,
                          label: 'Max Duration',
                          value: '${facility.maxBookingHours} hours'),
                      _InfoTile(
                          icon: Icons.payments_outlined,
                          label: 'Booking Fee',
                          value: facility.bookingFeePerHour == null
                              ? 'Free'
                              : '₹${facility.bookingFeePerHour}/hr'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text('About',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(facility.description,
                      style: TextStyle(
                          color: Colors.grey.shade700, height: 1.5)),
                  const SizedBox(height: 20),
                  if (facility.amenities.isNotEmpty) ...[
                    Text('Amenities',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: facility.amenities
                          .map((a) => Chip(
                                label: Text(a),
                                avatar: const Icon(Icons.check_circle,
                                    size: 16,
                                    color: AppTheme.successColor),
                              ))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: facility.isAvailable
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: () =>
                      context.push('/book/${facility.id}'),
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Book This Facility'),
                ),
              ),
            )
          : null,
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 24),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 13),
              textAlign: TextAlign.center),
          const SizedBox(height: 2),
          Text(label,
              style:
                  TextStyle(color: Colors.grey.shade600, fontSize: 11),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
