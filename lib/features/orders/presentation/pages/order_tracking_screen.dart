import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/demo_data_notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/responsive_content.dart';

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _orderController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _requestedTracking = false;

  @override
  void dispose() {
    _orderController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: strings.trackOrder,
              showBack: true,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: ResponsiveContent(
                maxWidth: 760,
                padding: EdgeInsets.zero,
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.medium),
                  children: [
                    const DemoDataNotice(),
                    const SizedBox(height: AppSpacing.medium),
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _orderController,
                            decoration: InputDecoration(
                              labelText: strings.orderNumber,
                            ),
                            validator: _required,
                          ),
                          const SizedBox(height: AppSpacing.small),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: strings.phoneNumber,
                            ),
                            validator: _required,
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          PrimaryButton(
                            label: strings.track,
                            icon: Icons.local_shipping_outlined,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                    if (_requestedTracking) ...[
                      const SizedBox(height: AppSpacing.large),
                      Text(
                        strings.trackingNotConfigured,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.secondaryText),
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      _TrackingTimeline(strings: strings),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.of(context).requiredField;
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _requestedTracking = true);
  }
}

class _TrackingTimeline extends StatelessWidget {
  const _TrackingTimeline({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final stages = [
      strings.orderReceived,
      strings.orderConfirmed,
      strings.orderPreparing,
      strings.orderOutForDelivery,
      strings.orderDelivered,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          children: [
            for (var index = 0; index < stages.length; index++)
              Row(
                children: [
                  Column(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.cardBorder,
                            width: 2,
                          ),
                        ),
                      ),
                      if (index < stages.length - 1)
                        Container(
                          width: 2,
                          height: 32,
                          color: AppColors.cardBorder,
                        ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.medium),
                  Expanded(
                    child: Text(
                      stages[index],
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.secondaryText),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
