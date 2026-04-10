import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/event_detail_provider.dart';
import '../models/event_model.dart';
import '../models/task_model.dart';
import '../models/vendor_model.dart';
import '../models/food_model.dart';
import '../services/weather_service.dart';
import '../services/gemini_service.dart';
import '../widgets/app_theme.dart';
import '../widgets/common_widgets.dart';

class EventDetailScreen extends StatelessWidget {
  final EventModel event;
  const EventDetailScreen({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => EventDetailProvider(event),
      child: const _EventDetailView(),
    );
  }
}

class _EventDetailView extends StatefulWidget {
  const _EventDetailView();

  @override
  State<_EventDetailView> createState() => _EventDetailViewState();
}

class _EventDetailViewState extends State<_EventDetailView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _weather;
  bool _loadingWeather = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadWeather());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadWeather() async {
    final event = context.read<EventDetailProvider>().event;
    if (!mounted) return;
    setState(() => _loadingWeather = true);
    final data = await WeatherService.fetchWeather(event.city);
    if (!mounted) return;
    setState(() {
      _weather = data;
      _loadingWeather = false;
    });
  }

  // ── Add Task Dialog ───────────────────────────────────────────────────
  Future<void> _addTask() async {
    final provider = context.read<EventDetailProvider>();
    final titleCtrl = TextEditingController();
    DateTime dueDate = DateTime.now();
    String? titleErr;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setInner) => AlertDialog(
          backgroundColor: AppColors.background,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Add Task'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: titleCtrl,
                hint: 'Task title',
                icon: Icons.task_alt_rounded,
                errorText: titleErr,
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2035),
                    initialDate: dueDate,
                  );
                  if (picked != null) setInner(() => dueDate = picked);
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.date_range_rounded,
                          color: AppColors.primaryDark),
                      const SizedBox(width: 12),
                      Text(dueDate.toIso8601String().split('T').first),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryDark),
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) {
                  setInner(() => titleErr = 'Enter a task title');
                  return;
                }
                await provider.addTask(TaskModel(
                  eventId: provider.event.id!,
                  title: titleCtrl.text.trim(),
                  dueDate: dueDate.toIso8601String().split('T').first,
                  isDone: 0,
                ));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
  }

  // ── Add Vendor Dialog ─────────────────────────────────────────────────
  Future<void> _addVendor() async {
    final provider = context.read<EventDetailProvider>();
    final nameCtrl = TextEditingController();
    final categoryCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final costCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.background,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Add Vendor'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                  controller: nameCtrl,
                  hint: 'Vendor name',
                  icon: Icons.storefront_rounded),
              const SizedBox(height: 12),
              AppTextField(
                  controller: categoryCtrl,
                  hint: 'Category (Caterer, DJ…)',
                  icon: Icons.category_rounded),
              const SizedBox(height: 12),
              AppTextField(
                  controller: contactCtrl,
                  hint: 'Contact number',
                  icon: Icons.phone_rounded,
                  keyboardType: TextInputType.phone),
              const SizedBox(height: 12),
              AppTextField(
                  controller: costCtrl,
                  hint: 'Cost ₹',
                  icon: Icons.currency_rupee_rounded,
                  keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            style:
            FilledButton.styleFrom(backgroundColor: AppColors.primaryDark),
            onPressed: () async {
              if ([nameCtrl, categoryCtrl, contactCtrl, costCtrl]
                  .any((c) => c.text.trim().isEmpty)) return;
              await provider.addVendor(VendorModel(
                eventId: provider.event.id!,
                name: nameCtrl.text.trim(),
                category: categoryCtrl.text.trim(),
                contact: contactCtrl.text.trim(),
                cost: double.tryParse(costCtrl.text.trim()) ?? 0.0,
              ));
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    categoryCtrl.dispose();
    contactCtrl.dispose();
    costCtrl.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Consumer<EventDetailProvider>(
      builder: (context, provider, _) {
        final event = provider.event;

        return Scaffold(
          appBar: AppBar(title: Text(event.title)),
          body: Column(
            children: [
              // ── Event summary card ────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(event.type,
                          style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(event.venue,
                          style: const TextStyle(
                              fontSize: 20,
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          InfoChip(Icons.date_range_rounded, event.date),
                          InfoChip(Icons.groups_rounded,
                              '${event.guestCount} guests'),
                          InfoChip(Icons.currency_rupee_rounded,
                              '₹${event.budget.toStringAsFixed(0)}'),
                          InfoChip(
                              Icons.location_city_rounded, event.city),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // ── Tabs ──────────────────────────────────────────────────
              TabBar(
                controller: _tabController,
                labelColor: AppColors.primaryDark,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primaryDark,
                tabs: const [
                  Tab(text: 'Tasks'),
                  Tab(text: 'Vendors'),
                  Tab(text: 'Menu AI'),
                  Tab(text: 'Weather'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _TasksTab(provider: provider, onAdd: _addTask),
                    _VendorsTab(provider: provider, onAdd: _addVendor),
                    _MenuArchitectTab(provider: provider),
                    _WeatherTab(
                      city: event.city,
                      weather: _weather,
                      loading: _loadingWeather,
                      onRefresh: _loadWeather,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Tasks Tab ─────────────────────────────────────────────────────────────

class _TasksTab extends StatelessWidget {
  final EventDetailProvider provider;
  final VoidCallback onAdd;
  const _TasksTab({required this.provider, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final tasks = provider.tasks;
    return Column(
      children: [
        Expanded(
          child: tasks.isEmpty
              ? const Padding(
            padding: EdgeInsets.all(18),
            child: EmptyCard(
              icon: Icons.task_alt_rounded,
              title: 'No tasks yet',
              subtitle: 'Add a checklist item for this event.',
            ),
          )
              : ListView(
            padding: const EdgeInsets.all(18),
            children: [
              SummaryBox(
                color: AppColors.mint,
                title: 'Checklist Progress',
                value:
                '${provider.completedTasks} / ${tasks.length}',
                subtitle: 'tasks completed',
                extra: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: tasks.isEmpty
                        ? 0
                        : provider.completedTasks / tasks.length,
                    minHeight: 8,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.success),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ...tasks.map((task) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: CheckboxListTile(
                    title: Text(
                      task.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        decoration: task.isDone == 1
                            ? TextDecoration.lineThrough
                            : null,
                        color: task.isDone == 1
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text('Due: ${task.dueDate}'),
                    value: task.isDone == 1,
                    activeColor: AppColors.primaryDark,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    onChanged: (_) => provider.toggleTask(task),
                    secondary: IconButton(
                      onPressed: () async {
                        final ok = await confirmDelete(
                            context, task.title);
                        if (ok) provider.removeTask(task.id!);
                      },
                      icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.danger),
                    ),
                  ),
                ),
              )),
            ],
          ),
        ),
        _AddButton(label: 'Add Task', onPressed: onAdd),
      ],
    );
  }
}

// ── Vendors Tab ───────────────────────────────────────────────────────────

class _VendorsTab extends StatelessWidget {
  final EventDetailProvider provider;
  final VoidCallback onAdd;
  const _VendorsTab({required this.provider, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final vendors = provider.vendors;
    return Column(
      children: [
        Expanded(
          child: vendors.isEmpty
              ? const Padding(
            padding: EdgeInsets.all(18),
            child: EmptyCard(
              icon: Icons.storefront_rounded,
              title: 'No vendors yet',
              subtitle: 'Add caterers, decorators, DJs and more.',
            ),
          )
              : ListView(
            padding: const EdgeInsets.all(18),
            children: [
              SummaryBox(
                color: AppColors.peach,
                title: 'Budget Tracker',
                value:
                '₹${provider.totalVendorCost.toStringAsFixed(0)}',
                subtitle: 'spent across ${vendors.length} vendors',
                extra: BudgetBar(
                  used: provider.totalVendorCost,
                  total: provider.event.budget,
                ),
              ),
              const SizedBox(height: 14),
              ...vendors.map((v) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SoftTile(
                  icon: Icons.storefront_rounded,
                  title: v.name,
                  subtitle:
                  '${v.category} • ${v.contact}\n₹${v.cost.toStringAsFixed(0)}',
                  trailing: IconButton(
                    onPressed: () async {
                      final ok =
                      await confirmDelete(context, v.name);
                      if (ok) provider.removeVendor(v.id!);
                    },
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.danger),
                  ),
                ),
              )),
            ],
          ),
        ),
        _AddButton(label: 'Add Vendor', onPressed: onAdd),
      ],
    );
  }
}

// ── Menu Architect Tab ────────────────────────────────────────────────────

class _MenuArchitectTab extends StatefulWidget {
  final EventDetailProvider provider;
  const _MenuArchitectTab({required this.provider});

  @override
  State<_MenuArchitectTab> createState() => _MenuArchitectTabState();
}

class _MenuArchitectTabState extends State<_MenuArchitectTab> {
  final TextEditingController _prefCtrl = TextEditingController();

  bool _generating = false;
  String? _errorMsg;
  List<Map<String, dynamic>> _suggestions = [];
  final Set<int> _rejectedIndexes = {};

  @override
  void dispose() {
    _prefCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final pref = _prefCtrl.text.trim();
    if (pref.isEmpty) {
      setState(() => _errorMsg = 'Describe your preference first.');
      return;
    }
    final event = widget.provider.event;

    setState(() {
      _generating = true;
      _errorMsg = null;
      _suggestions = [];
      _rejectedIndexes.clear();
    });

    final result = await GeminiService.generateMenu(
      eventType: event.type,
      guestCount: event.guestCount,
      budget: event.budget,
      city: event.city,
      userPreference: pref,
    );

    if (!mounted) return;
    setState(() {
      _generating = false;
      _suggestions = result;
      if (result.isEmpty) {
        _errorMsg = 'Could not generate a menu. Please try again.';
      }
    });
  }

  Future<void> _saveAccepted() async {
    final accepted = <FoodModel>[];
    for (int i = 0; i < _suggestions.length; i++) {
      if (_rejectedIndexes.contains(i)) continue;
      final d = _suggestions[i];
      accepted.add(FoodModel(
        eventId: widget.provider.event.id!,
        itemName: d['itemName'] as String? ?? 'Dish',
        category: d['category'] as String? ?? 'Main Course',
        servings: (d['servings'] as num?)?.toInt() ?? widget.provider.event.guestCount,
        calories: (d['calories'] as num?)?.toInt() ?? 0,
        healthTag: d['healthTag'] as String? ?? 'Moderate',
        estimatedCost: (d['estimatedCost'] as num?)?.toDouble() ?? 0.0,
      ));
    }

    await widget.provider.addFoodBatch(accepted);

    if (!mounted) return;
    setState(() {
      _suggestions = [];
      _rejectedIndexes.clear();
      _prefCtrl.clear();
    });

    if (mounted) {
      showAppSnackBar(context,
          '${accepted.length} dishes saved to your menu!');
    }
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'Starters':
        return AppColors.peach;
      case 'Main Course':
        return AppColors.rose;
      case 'Breads':
        return AppColors.butter;
      case 'Rice & Biryani':
        return AppColors.mint;
      case 'Desserts':
        return AppColors.lavender;
      case 'Beverages':
        return const Color(0xFFD6EAF8);
      default:
        return AppColors.border;
    }
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Starters':
        return Icons.lunch_dining_rounded;
      case 'Main Course':
        return Icons.dinner_dining_rounded;
      case 'Breads':
        return Icons.bakery_dining_rounded;
      case 'Rice & Biryani':
        return Icons.rice_bowl_rounded;
      case 'Desserts':
        return Icons.icecream_rounded;
      case 'Beverages':
        return Icons.local_drink_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final foods = widget.provider.foods;

    if (_suggestions.isNotEmpty) {
      return _buildReviewScreen();
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              // ── AI prompt input card ────────────────────────────────
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.lavender, AppColors.rose],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded,
                              color: AppColors.primaryDark, size: 20),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'AI Menu Architect',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Describe your preference and get a complete, '
                          'culturally-accurate menu for ${widget.provider.event.guestCount} guests — '
                          'with realistic cost estimates.',
                      style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.45,
                          fontSize: 13.5),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _prefCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText:
                        'e.g. "North Indian vegetarian, traditional, one live counter"\n'
                            '"Mughlai non-veg, biryani focus, no pork"\n'
                            '"South Indian, full meals style"',
                        hintStyle: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                        filled: true,
                        fillColor: Colors.white,
                        errorText: _errorMsg,
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: _generating ? null : _generate,
                        icon: _generating
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                            : const Icon(Icons.auto_awesome_rounded),
                        label: Text(_generating
                            ? 'Crafting your menu…'
                            : 'Generate Menu'),
                      ),
                    ),
                    if (!GeminiService.isConfigured)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.butter,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            '⚠️ Gemini API key not set. A sample menu will be generated. '
                                'Add your key in lib/services/gemini_service.dart for real AI menus.',
                            style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 12.5,
                                height: 1.4),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Saved menu (from DB) ────────────────────────────────
              if (foods.isEmpty)
                const EmptyCard(
                  icon: Icons.restaurant_menu_rounded,
                  title: 'No menu yet',
                  subtitle:
                  'Describe your event food preference above and tap Generate Menu.',
                )
              else ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Food Budget Impact',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '₹${widget.provider.totalFoodCost.toStringAsFixed(0)}',
                            style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary),
                          ),
                          Text(
                            '${((widget.provider.totalFoodCost / widget.provider.event.budget) * 100).toStringAsFixed(1)}% of budget',
                            style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      BudgetBar(
                        used: widget.provider.totalFoodCost,
                        total: widget.provider.event.budget,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${foods.length} dishes • '
                            '${foods.fold(0, (s, f) => s + f.servings)} total servings',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ..._buildGroupedMenu(foods, context),
              ],
              const SizedBox(height: 100),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildGroupedMenu(
      List<FoodModel> foods, BuildContext context) {
    final Map<String, List<FoodModel>> grouped = {};
    for (final f in foods) {
      grouped.putIfAbsent(f.category, () => []).add(f);
    }

    final widgets = <Widget>[];
    grouped.forEach((category, items) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 4),
          child: Row(
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _categoryColor(category),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_categoryIcon(category),
                        size: 14, color: AppColors.textPrimary),
                    const SizedBox(width: 6),
                    Text(category,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.textPrimary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

      for (final food in items) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _categoryColor(category),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_categoryIcon(category),
                        color: AppColors.primaryDark),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(food.itemName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                fontSize: 15)),
                        const SizedBox(height: 3),
                        Text(
                          '${food.servings} servings • ${food.calories} kcal',
                          style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            HealthTagChip(tag: food.healthTag),
                            const SizedBox(width: 8),
                            if (food.estimatedCost > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.mint,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '₹${food.estimatedCost.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      final ok =
                      await confirmDelete(context, food.itemName);
                      if (ok) widget.provider.removeFood(food.id!);
                    },
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.danger),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    });
    return widgets;
  }

  Widget _buildReviewScreen() {
    final accepted = <int>[];
    for (int i = 0; i < _suggestions.length; i++) {
      if (!_rejectedIndexes.contains(i)) accepted.add(i);
    }

    double totalCost = 0;
    for (final i in accepted) {
      totalCost +=
          (_suggestions[i]['estimatedCost'] as num?)?.toDouble() ?? 0;
    }

    final Map<String, List<int>> grouped = {};
    for (int i = 0; i < _suggestions.length; i++) {
      if (_rejectedIndexes.contains(i)) continue;
      final cat =
          _suggestions[i]['category'] as String? ?? 'Main Course';
      grouped.putIfAbsent(cat, () => []).add(i);
    }

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(18, 12, 18, 0),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.lavender,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      color: AppColors.primaryDark, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'AI generated ${_suggestions.length} dishes',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${accepted.length} accepted • ₹${totalCost.toStringAsFixed(0)} estimated • '
                    'Swipe left or tap ✕ to remove a dish',
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.4),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            children: [
              ...grouped.entries.expand((entry) {
                final category = entry.key;
                final indexes = entry.value;
                return [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 4),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _categoryColor(category),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_categoryIcon(category),
                                  size: 14,
                                  color: AppColors.textPrimary),
                              const SizedBox(width: 6),
                              Text(category,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: AppColors.textPrimary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...indexes.map((i) => _SuggestionCard(
                    dish: _suggestions[i],
                    categoryColor: _categoryColor(category),
                    categoryIcon: _categoryIcon(category),
                    onRemove: () =>
                        setState(() => _rejectedIndexes.add(i)),
                  )),
                ];
              }),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _generate,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Regenerate Menu'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
              ),
              onPressed: accepted.isEmpty ? null : _saveAccepted,
              icon: const Icon(Icons.check_circle_rounded),
              label: Text(
                  'Save ${accepted.length} dish${accepted.length == 1 ? '' : 'es'} to Menu'),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Individual suggestion card (dismissible) ──────────────────────────────

class _SuggestionCard extends StatelessWidget {
  final Map<String, dynamic> dish;
  final Color categoryColor;
  final IconData categoryIcon;
  final VoidCallback onRemove;

  const _SuggestionCard({
    required this.dish,
    required this.categoryColor,
    required this.categoryIcon,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final name = dish['itemName'] as String? ?? 'Dish';
    final servings = dish['servings'] as int? ?? 0;
    final calories = dish['calories'] as int? ?? 0;
    final healthTag = dish['healthTag'] as String? ?? 'Moderate';
    final cost = (dish['estimatedCost'] as num?)?.toDouble() ?? 0.0;

    return Dismissible(
      key: Key(name + servings.toString()),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.danger.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_rounded, color: AppColors.danger),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: categoryColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(categoryIcon, color: AppColors.primaryDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          fontSize: 15)),
                  const SizedBox(height: 3),
                  Text(
                    '$servings servings • $calories kcal',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12.5),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      HealthTagChip(tag: healthTag),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '₹${cost.toStringAsFixed(0)}',
                          style: const TextStyle(
                              color: AppColors.success,
                              fontWeight: FontWeight.w700,
                              fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.rose,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.close_rounded,
                    color: AppColors.danger, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Weather Tab ───────────────────────────────────────────────────────────

class _WeatherTab extends StatelessWidget {
  final String city;
  final Map<String, dynamic>? weather;
  final bool loading;
  final VoidCallback onRefresh;

  const _WeatherTab({
    required this.city,
    required this.weather,
    required this.loading,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        if (loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          )
        else if (weather == null)
          Column(
            children: [
              const EmptyCard(
                icon: Icons.error_outline_rounded,
                title: 'Could not load weather',
                subtitle: 'Check the city name or your internet connection.',
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          )
        else
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Weather for $city',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 14),
                // ── Icon + Temp row ───────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      weather!['icon'] as String? ?? '🌡️',
                      style: const TextStyle(fontSize: 48),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${weather!['temp']}°C',
                          style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark),
                        ),
                        Text(
                          weather!['description'] as String? ?? '',
                          style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    InfoChip(Icons.water_drop_outlined,
                        'Humidity ${weather!['humidity']}%'),
                    InfoChip(Icons.air_rounded,
                        'Wind ${weather!['windSpeed']} km/h'),
                    InfoChip(Icons.thermostat_rounded,
                        'Feels ${weather!['feelsLike']}°C'),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.butter,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '💡 ${weather!['eventTip'] as String? ?? 'Check local forecast closer to the event date.'}',
                    style: const TextStyle(
                        color: AppColors.textPrimary, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ── Shared Add Button ─────────────────────────────────────────────────────

class _AddButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _AddButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(18),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryDark,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18)),
        ),
        onPressed: onPressed,
        icon: const Icon(Icons.add_rounded),
        label: Text(label),
      ),
    ),
  );
}