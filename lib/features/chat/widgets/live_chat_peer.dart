import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/app_user.dart';
import '../../../models/chat.dart';
import '../../../providers/misc_providers.dart';

class LiveChatPeer extends StatefulWidget {
  final Chat chat;
  final String viewerUid;
  final Widget Function(BuildContext, String name, String photoUrl) builder;

  const LiveChatPeer({
    super.key,
    required this.chat,
    required this.viewerUid,
    required this.builder,
  });

  @override
  State<LiveChatPeer> createState() => _LiveChatPeerState();
}

class _LiveChatPeerState extends State<LiveChatPeer> {
  ProfileProvider? _provider;
  String? _peerId;
  String? _viewerUid;
  Stream<AppUser?>? _profile;

  void _bind() {
    final provider = context.read<ProfileProvider>();
    final peerId = widget.chat.peerIdFor(widget.viewerUid);
    if (identical(provider, _provider) &&
        peerId == _peerId &&
        widget.viewerUid == _viewerUid) {
      return;
    }
    _provider = provider;
    _peerId = peerId;
    _viewerUid = widget.viewerUid;
    _profile = peerId == null ? null : provider.watchUser(peerId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bind();
  }

  @override
  void didUpdateWidget(covariant LiveChatPeer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bind();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<AppUser?>(
    // Reset the old snapshot when the peer or account changes.
    key: ValueKey((_viewerUid, _peerId)),
    stream: _profile,
    builder: (context, snapshot) {
      final user = snapshot.data?.id == _peerId ? snapshot.data : null;
      final currentName = user?.name.trim() ?? '';
      final fallback = widget.chat.peerSavedNameFor(widget.viewerUid);
      return widget.builder(
        context,
        currentName.isNotEmpty
            ? currentName
            : fallback.isNotEmpty
            ? fallback
            : 'مستخدم',
        user?.photoUrl ?? '',
      );
    },
  );
}
