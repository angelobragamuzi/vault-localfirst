import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/location_service.dart';
import '../../data/models/vault_item.dart';
import '../../data/vault_repository.dart';
import '../widgets/empty_vault_state.dart';
import '../widgets/loading_vault_state.dart';
import '../widgets/vault_item_card.dart';
import 'item_detail_page.dart';
import 'upload_item_page.dart';
import 'vault_session.dart';

const _homePurple = Color(0xFF8F65FF);
const _homeDeep = Color(0xFF05030E);
const _homePanel = Color(0xD80A071A);

class VaultHomePage extends StatefulWidget {
  const VaultHomePage({
    super.key,
    required this.repository,
    required this.locationService,
    required this.session,
    required this.userName,
    required this.onSignOut,
  });

  final VaultRepository repository;
  final LocationService locationService;
  final VaultSession session;
  final String userName;
  final VoidCallback onSignOut;

  @override
  State<VaultHomePage> createState() => _VaultHomePageState();
}

class _VaultHomePageState extends State<VaultHomePage> {
  final _searchController = TextEditingController();
  late Future<List<VaultItem>> _itemsFuture;
  late VaultSession _session;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _session = widget.session;
    _itemsFuture = _loadItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<VaultItem>> _loadItems() {
    return widget.repository.listItemsForLocation(
      location: _session.location,
      locationService: widget.locationService,
    );
  }

  Future<void> _refresh() async {
    final location = await widget.locationService.getCurrentLocation();
    final container = await widget.repository.getOrCreateContainerForLocation(
      location: location,
      locationService: widget.locationService,
    );
    final itemsFuture = widget.repository.listItemsForLocation(
      location: location,
      locationService: widget.locationService,
    );

    setState(() {
      _session = VaultSession(location: location, container: container);
      _itemsFuture = itemsFuture;
    });

    await itemsFuture;
  }

  Future<void> _openUpload() async {
    final didUpload = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => UploadItemPage(
          repository: widget.repository,
          locationService: widget.locationService,
        ),
      ),
    );

    if (didUpload == true && mounted) {
      setState(() => _itemsFuture = _loadItems());
    }
  }

  void _openItem(VaultItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailPage(
          repository: widget.repository,
          locationService: widget.locationService,
          itemId: item.id,
        ),
      ),
    );
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
      }
    });
  }

  List<VaultItem> _filterItems(List<VaultItem> items) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      return items;
    }

    return items.where((item) {
      final title = item.title.isEmpty ? item.fileName : item.title;
      return title.toLowerCase().contains(query) ||
          item.fileName.toLowerCase().contains(query) ||
          item.mimeType.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: _homeDeep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('background.png', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xE8000000),
                  Color(0xC9050311),
                  Color(0xF5050311),
                ],
                stops: [0, .42, 1],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: FutureBuilder<List<VaultItem>>(
              future: _itemsFuture,
              builder: (context, snapshot) {
                final items = _filterItems(snapshot.data ?? const []);

                return RefreshIndicator(
                  onRefresh: _refresh,
                  color: _homePurple,
                  backgroundColor: _homePanel,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 106),
                    children: [
                      _HomeTopBar(
                        userName: widget.userName,
                        isSearching: _isSearching,
                        onSearch: _toggleSearch,
                        onSignOut: widget.onSignOut,
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: _isSearching
                            ? Padding(
                                padding: const EdgeInsets.only(top: 20),
                                child: _SearchField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 24),
                      const _VaultsSectionTitle(),
                      const SizedBox(height: 14),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const SizedBox(height: 260, child: LoadingVaultState())
                      else if (snapshot.hasError)
                        _ErrorState(
                          message:
                              'Não foi possível carregar os arquivos deste local.',
                          onRetry: () => setState(() {
                            _itemsFuture = _loadItems();
                          }),
                        )
                      else if (items.isEmpty)
                        const SizedBox(height: 300, child: EmptyVaultState())
                      else
                        ...items.map(
                          (item) => VaultItemCard(
                            item: item,
                            onTap: () => _openItem(item),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _AddVaultButton(onTap: _openUpload),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({
    required this.userName,
    required this.isSearching,
    required this.onSearch,
    required this.onSignOut,
  });

  final String userName;
  final bool isSearching;
  final VoidCallback onSearch;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PopupMenuButton<_VaultMenuAction>(
          tooltip: userName,
          color: const Color(0xFF120B25),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: _homePurple.withValues(alpha: .3)),
          ),
          onSelected: (action) {
            switch (action) {
              case _VaultMenuAction.signOut:
                onSignOut();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem<_VaultMenuAction>(
              enabled: false,
              child: Text(userName),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem<_VaultMenuAction>(
              value: _VaultMenuAction.signOut,
              child: Row(
                children: [
                  Icon(Icons.logout, size: 20),
                  SizedBox(width: 10),
                  Text('Sair'),
                ],
              ),
            ),
          ],
          child: const _CircleAction(icon: Icons.menu_rounded),
        ),
        const Expanded(child: _VaultLogo()),
        _CircleAction(
          icon: isSearching ? Icons.close_rounded : Icons.search_rounded,
          tooltip: isSearching ? 'Fechar busca' : 'Buscar',
          onTap: onSearch,
        ),
      ],
    );
  }
}

class _VaultLogo extends StatelessWidget {
  const _VaultLogo();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'V A U L T',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: _homePurple,
        fontSize: 24,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.icon, this.tooltip, this.onTap});

  final IconData icon;
  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final button = Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xB20B0718),
        border: Border.all(color: _homePurple.withValues(alpha: .14)),
      ),
      child: Icon(icon, color: Colors.white.withValues(alpha: .86), size: 28),
    );

    if (onTap == null) {
      return button;
    }

    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: button,
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: true,
      onChanged: onChanged,
      cursorColor: _homePurple,
      style: const TextStyle(color: AppTheme.primaryText),
      decoration: InputDecoration(
        hintText: 'Buscar arquivos',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: const Color(0xE60B0718),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _homePurple.withValues(alpha: .26)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _homePurple.withValues(alpha: .72)),
        ),
      ),
    );
  }
}

class _VaultsSectionTitle extends StatelessWidget {
  const _VaultsSectionTitle();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Vaults deste local',
      style: TextStyle(
        color: AppTheme.primaryText,
        fontSize: 24,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _AddVaultButton extends StatelessWidget {
  const _AddVaultButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Guardar arquivo',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF211143),
            border: Border.all(color: _homePurple.withValues(alpha: .55)),
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 40),
        ),
      ),
    );
  }
}

enum _VaultMenuAction { signOut }

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.accent),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.secondaryText),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}
