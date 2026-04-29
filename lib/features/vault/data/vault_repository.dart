import 'dart:typed_data';
import 'dart:math' as math;

import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../../../core/location_service.dart';
import '../../../core/supabase_config.dart';
import '../../auth/data/auth_user.dart';
import 'models/vault_container.dart';
import 'models/vault_item.dart';

class VaultRepositoryException implements Exception {
  const VaultRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class VaultUpload {
  const VaultUpload({
    required this.bytes,
    required this.fileName,
    required this.title,
    this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;
  final String title;
  final String? mimeType;
}

class VaultRepository {
  VaultRepository(this._client, this.user);

  final SupabaseClient _client;
  final AuthUser user;

  Future<VaultContainer> getOrCreateContainerForLocation({
    required LocationSnapshot location,
    required LocationService locationService,
  }) async {
    try {
      final nearbyContainers = await findNearbyContainers(
        location: location,
        locationService: locationService,
      );

      if (nearbyContainers.isNotEmpty) {
        return nearbyContainers.first;
      }

      final created = await _client
          .from('containers')
          .insert({
            'user_id': user.id,
            'latitude': location.latitude,
            'longitude': location.longitude,
            'radius_meters': LocationService.accessRadiusMeters,
          })
          .select()
          .single();

      return VaultContainer.fromJson(created);
    } on Object catch (error) {
      throw VaultRepositoryException('Falha ao preparar o Vault: $error');
    }
  }

  Future<List<VaultContainer>> findNearbyContainers({
    required LocationSnapshot location,
    required LocationService locationService,
  }) async {
    try {
      final radius = LocationService.accessRadiusMeters;
      final latitudeDelta = radius / 111320;
      final latitudeCos = math.cos(location.latitude * math.pi / 180).abs();
      final longitudeDelta = radius / (111320 * latitudeCos.clamp(0.01, 1));

      final rows = await _client
          .from('containers')
          .select()
          .gte('latitude', location.latitude - latitudeDelta)
          .lte('latitude', location.latitude + latitudeDelta)
          .gte('longitude', location.longitude - longitudeDelta)
          .lte('longitude', location.longitude + longitudeDelta)
          .order('created_at');

      final containers = rows
          .map<VaultContainer>(VaultContainer.fromJson)
          .toList();

      containers.sort((a, b) {
        final distanceA = distanceFromLocation(a, location, locationService);
        final distanceB = distanceFromLocation(b, location, locationService);
        return distanceA.compareTo(distanceB);
      });

      return containers.where((container) {
        final distance = distanceFromLocation(
          container,
          location,
          locationService,
        );
        return distance <= container.radiusMeters;
      }).toList();
    } on Object catch (error) {
      throw VaultRepositoryException(
        'Falha ao detectar Vaults próximos: $error',
      );
    }
  }

  double distanceFromLocation(
    VaultContainer container,
    LocationSnapshot location,
    LocationService locationService,
  ) {
    return locationService.distanceBetweenMeters(
      startLatitude: location.latitude,
      startLongitude: location.longitude,
      endLatitude: container.latitude,
      endLongitude: container.longitude,
    );
  }

  Future<List<VaultItem>> listItems(String containerId) async {
    try {
      final rows = await _client
          .from('items')
          .select()
          .eq('container_id', containerId)
          .order('created_at', ascending: false);

      return rows.map<VaultItem>((row) => VaultItem.fromJson(row)).toList();
    } on Object catch (error) {
      throw VaultRepositoryException('Falha ao carregar arquivos: $error');
    }
  }

  Future<List<VaultItem>> listItemsForLocation({
    required LocationSnapshot location,
    required LocationService locationService,
  }) async {
    final containers = await findNearbyContainers(
      location: location,
      locationService: locationService,
    );

    return listItemsForContainers(containers);
  }

  Future<List<VaultItem>> listItemsForContainers(
    List<VaultContainer> containers,
  ) async {
    final containerIds = containers.map((container) => container.id).toSet();

    if (containerIds.isEmpty) {
      return const [];
    }

    try {
      final rows = await _client
          .from('items')
          .select()
          .inFilter('container_id', containerIds.toList())
          .order('created_at', ascending: false);

      return rows.map<VaultItem>((row) => VaultItem.fromJson(row)).toList();
    } on Object catch (error) {
      throw VaultRepositoryException('Falha ao carregar arquivos: $error');
    }
  }

  Future<VaultContainer> getContainerById(String containerId) async {
    try {
      final row = await _client
          .from('containers')
          .select()
          .eq('id', containerId)
          .maybeSingle();

      if (row == null) {
        throw const VaultRepositoryException(
          'Local do arquivo não encontrado.',
        );
      }

      return VaultContainer.fromJson(row);
    } on VaultRepositoryException {
      rethrow;
    } on Object catch (error) {
      throw VaultRepositoryException(
        'Falha ao carregar local do arquivo: $error',
      );
    }
  }

  Future<VaultItem> getItemById(String itemId) async {
    try {
      final row = await _client
          .from('items')
          .select()
          .eq('id', itemId)
          .maybeSingle();

      if (row == null) {
        throw const VaultRepositoryException('Arquivo não encontrado.');
      }

      return VaultItem.fromJson(row);
    } on VaultRepositoryException {
      rethrow;
    } on Object catch (error) {
      throw VaultRepositoryException('Falha ao abrir arquivo: $error');
    }
  }

  Future<VaultItem> getItemForCurrentLocation({
    required String itemId,
    required LocationSnapshot location,
    required LocationService locationService,
  }) async {
    try {
      final item = await getItemById(itemId);
      final container = await getContainerById(item.containerId);
      final distance = distanceFromLocation(
        container,
        location,
        locationService,
      );

      if (distance > container.radiusMeters) {
        throw const VaultRepositoryException(
          'Este item só pode ser acessado no local onde foi guardado.',
        );
      }

      return item;
    } on VaultRepositoryException {
      rethrow;
    } on Object catch (error) {
      throw VaultRepositoryException('Falha ao abrir arquivo: $error');
    }
  }

  Future<VaultItem> uploadItem({
    required VaultContainer container,
    required VaultUpload upload,
  }) async {
    try {
      final safeName = upload.fileName.replaceAll(
        RegExp(r'[^a-zA-Z0-9._-]'),
        '_',
      );
      final extension = p.extension(safeName);
      final timestamp = DateTime.now().microsecondsSinceEpoch;
      final storagePath = '${user.id}/${container.id}/$timestamp$extension';
      final mimeType =
          upload.mimeType ??
          lookupMimeType(upload.fileName, headerBytes: upload.bytes);
      final resolvedMimeType = mimeType ?? 'application/octet-stream';
      final fileType = resolvedMimeType.startsWith('image/') ? 'image' : 'file';

      await _client.storage
          .from(SupabaseConfig.bucketName)
          .uploadBinary(
            storagePath,
            upload.bytes,
            fileOptions: FileOptions(
              contentType: resolvedMimeType,
              upsert: false,
            ),
          );

      final row = await _client
          .from('items')
          .insert(
            VaultItem(
              id: '',
              userId: user.id,
              containerId: container.id,
              title: upload.title.trim(),
              filePath: storagePath,
              fileName: upload.fileName,
              fileType: fileType,
              mimeType: resolvedMimeType,
              fileSize: upload.bytes.length,
              createdAt: DateTime.now(),
            ).toInsertJson(),
          )
          .select()
          .single();

      return VaultItem.fromJson(row);
    } on Object catch (error) {
      throw VaultRepositoryException('Falha ao guardar arquivo: $error');
    }
  }

  Future<String> createSignedUrl(VaultItem item) async {
    try {
      return _client.storage
          .from(SupabaseConfig.bucketName)
          .createSignedUrl(item.filePath, 60 * 10);
    } on Object catch (error) {
      throw VaultRepositoryException('Falha ao preparar acesso: $error');
    }
  }

  Future<Uint8List> downloadItem(VaultItem item) async {
    try {
      return _client.storage
          .from(SupabaseConfig.bucketName)
          .download(item.filePath);
    } on Object catch (error) {
      throw VaultRepositoryException('Falha ao baixar arquivo: $error');
    }
  }
}
