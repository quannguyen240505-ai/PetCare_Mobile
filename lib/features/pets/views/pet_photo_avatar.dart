import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:petcare_mobile/features/pets/models/pet_models.dart';
import 'package:petcare_mobile/features/pets/services/pet_actions.dart';

class PetPhotoAvatar extends StatefulWidget {
  const PetPhotoAvatar({
    super.key,
    required this.pet,
    required this.actions,
    required this.fallback,
    this.size = 48,
    this.preview,
  });

  final Pet? pet;
  final PetActions actions;
  final Widget fallback;
  final double size;
  final Uint8List? preview;

  @override
  State<PetPhotoAvatar> createState() => _PetPhotoAvatarState();
}

class _PetPhotoAvatarState extends State<PetPhotoAvatar> {
  Uint8List? _bytes;
  bool _loading = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PetPhotoAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.pet?.id != widget.pet?.id ||
        oldWidget.pet?.ownerUserId != widget.pet?.ownerUserId ||
        oldWidget.pet?.updatedAt != widget.pet?.updatedAt ||
        oldWidget.pet?.hasUploadedPhoto != widget.pet?.hasUploadedPhoto ||
        oldWidget.actions != widget.actions) {
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final pet = widget.pet;

    _bytes = null;
    _loading = false;

    if (pet == null ||
        !pet.hasUploadedPhoto ||
        !widget.actions.supportsPhotos) {
      return;
    }

    _loading = true;

    try {
      final result = await widget.actions.readPhoto(pet.id);

      if (!mounted || generation != _generation) return;

      setState(() {
        _bytes = result.data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;

      setState(() {
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    _bytes = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bytes = widget.preview ?? _bytes;

    Widget child = widget.fallback;

    if (bytes != null) {
      child = Image.memory(
        bytes,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        cacheWidth: (widget.size * MediaQuery.devicePixelRatioOf(context))
            .round(),
        errorBuilder: (_, _, _) => widget.fallback,
      );
    } else if (_loading) {
      child = const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return SizedBox.square(
      dimension: widget.size,
      child: ClipOval(child: child),
    );
  }
}
