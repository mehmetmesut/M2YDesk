import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/common/widgets/m2y_cam.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/peer_model.dart';

/// Shared column proportions and breakpoints for the desktop device table.
class M2yPeerTableLayout {
  M2yPeerTableLayout._();

  static const int nameFlex = 4;
  static const int idFlex = 2;
  static const int statusFlex = 2;
  static const double actionsWidth = 100.0;
  static const int maxVisibleTagDots = 5;
  static const double tagDotSpacing = 2.0;
}

/// Sticky header row for the desktop full-client device table.
class M2yPeerTableHeader extends StatelessWidget {
  const M2yPeerTableHeader({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final headerStyle = TextStyle(
      fontSize: M2yCam.yaziKucuk,
      fontWeight: FontWeight.w500,
      color: M2yCam.ikincil(context),
    );
    return Container(
      height: M2yCam.tabloBaslikYuksekligi,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: M2yCam.icCizgi(context),
            width: M2yCam.cizgiKalinligi,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: M2yCam.boslukSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: M2yPeerTableLayout.nameFlex,
            child: Text(
              translate('Name'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: headerStyle,
            ),
          ),
          const SizedBox(width: M2yCam.boslukSm),
          Expanded(
            flex: M2yPeerTableLayout.idFlex,
            child: Text(
              translate('ID'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: headerStyle,
            ),
          ),
          const SizedBox(width: M2yCam.boslukSm),
          Expanded(
            flex: M2yPeerTableLayout.statusFlex,
            child: Text(
              translate('Status'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: headerStyle,
            ),
          ),
          const SizedBox(width: M2yCam.boslukSm),
          const SizedBox(width: M2yPeerTableLayout.actionsWidth),
        ],
      ),
    );
  }
}

/// Dense single-line device row for the desktop full-client table view.
class M2yPeerTableRow extends StatefulWidget {
  final Peer peer;
  final String hostOrUser;
  final bool showNote;
  final bool showPasswordIcon;
  final bool multiSelectionMode;
  final bool selected;
  final List<Color> tagColors;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;
  final VoidCallback onLongPress;
  final ValueChanged<Offset> onSecondaryTap;
  final VoidCallback onConnect;
  final VoidCallback onFileTransfer;
  final Widget actionMore;

  const M2yPeerTableRow({
    Key? key,
    required this.peer,
    required this.hostOrUser,
    required this.showNote,
    required this.showPasswordIcon,
    required this.multiSelectionMode,
    required this.selected,
    required this.tagColors,
    required this.onTap,
    required this.onDoubleTap,
    required this.onLongPress,
    required this.onSecondaryTap,
    required this.onConnect,
    required this.onFileTransfer,
    required this.actionMore,
  }) : super(key: key);

  @override
  State<M2yPeerTableRow> createState() => _M2yPeerTableRowState();
}

class _M2yPeerTableRowState extends State<M2yPeerTableRow> {
  bool _hovered = false;

  String _tooltipMessage() {
    final parts = <String>[];
    if (widget.peer.tags.isNotEmpty) {
      parts.add('${translate('Tags')}: ${widget.peer.tags.join(', ')}');
    }
    if (widget.showNote && widget.peer.note.isNotEmpty) {
      parts.add(widget.peer.note);
    }
    if (parts.isEmpty &&
        widget.peer.alias.isNotEmpty &&
        widget.hostOrUser.isNotEmpty) {
      parts.add(widget.hostOrUser);
    }
    return parts.join('\n');
  }

  Widget _buildTagDots(List<Color> colors) {
    final count = colors.length > M2yPeerTableLayout.maxVisibleTagDots
        ? M2yPeerTableLayout.maxVisibleTagDots
        : colors.length;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: M2yCam.etiketNoktaBoyutu,
            height: M2yCam.etiketNoktaBoyutu,
            margin: EdgeInsets.only(
              left: i == 0 ? 0 : M2yPeerTableLayout.tagDotSpacing,
            ),
            decoration: BoxDecoration(
              color: colors[i],
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }

  Widget _buildConnectButton(BuildContext context) {
    final vurgu = M2yCam.vurgu(context);
    return Tooltip(
      message: translate('Connect'),
      child: Material(
        color: vurgu.withOpacity(_hovered ? 1 : 0.14),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: widget.onConnect,
          child: SizedBox.square(
            dimension: M2yCam.satirDugmeYuksekligi,
            child: Icon(
              Icons.arrow_forward_rounded,
              size: M2yCam.ikonOrta,
              color: _hovered ? Colors.white : vurgu,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFileTransferButton(BuildContext context) {
    return Tooltip(
      message: translate('Transfer file'),
      child: InkWell(
        borderRadius: BorderRadius.circular(M2yCam.yaricapSatir),
        onTap: widget.onFileTransfer,
        child: SizedBox(
          width: M2yCam.satirDugmeYuksekligi,
          height: M2yCam.satirDugmeYuksekligi,
          child: Icon(
            Icons.folder_outlined,
            size: M2yCam.ikonOrta,
            color: M2yCam.ikincil(context),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final peer = widget.peer;
    final displayName = peer.alias.isNotEmpty
        ? peer.alias
        : (widget.hostOrUser.isNotEmpty
            ? widget.hostOrUser
            : formatID(peer.id));
    final secondaryColor = M2yCam.ikincil(context);
    final statusColor = peer.online ? Colors.green : kColorWarn;
    final bgColor = _hovered
        ? M2yCam.girisDolgusu(context)
        : (widget.selected
            ? M2yCam.vurgu(context).withOpacity(0.10)
            : Colors.transparent);

    return Tooltip(
      message: _tooltipMessage(),
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onDoubleTap: widget.onDoubleTap,
          onLongPress: widget.onLongPress,
          onSecondaryTapUp: (details) =>
              widget.onSecondaryTap(details.globalPosition),
          child: Container(
            height: M2yCam.satirYuksekligi,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(M2yCam.yaricapSatir),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: M2yCam.boslukSm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: M2yPeerTableLayout.nameFlex,
                      child: Row(
                        children: [
                          Tooltip(
                            message: peer.platform,
                            // Simgeler farklı enlerde; adlar aynı hizadan başlasın.
                            child: SizedBox(
                              width: M2yCam.boslukLg + M2yCam.boslukXs,
                              child: Center(
                                child: ColorFiltered(
                                  colorFilter: ColorFilter.mode(
                                    secondaryColor,
                                    BlendMode.srcIn,
                                  ),
                                  child: getPlatformImage(
                                    peer.platform,
                                    size: M2yCam.ikonOrta,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: M2yCam.boslukSm),
                          if (widget.showPasswordIcon) ...[
                            Icon(
                              Icons.key,
                              size: M2yCam.yaziKucuk,
                              color: secondaryColor,
                            ),
                            const SizedBox(width: M2yCam.boslukXs),
                          ],
                          Flexible(
                            child: Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: M2yCam.yaziGovde,
                                color: M2yCam.metin(context),
                              ),
                            ),
                          ),
                          if (widget.tagColors.isNotEmpty) ...[
                            const SizedBox(width: M2yCam.boslukXs),
                            _buildTagDots(widget.tagColors),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: M2yCam.boslukSm),
                    Expanded(
                      flex: M2yPeerTableLayout.idFlex,
                      child: Text(
                        formatID(peer.id),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: M2yCam.yaziGovde,
                          color: secondaryColor,
                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: M2yCam.boslukSm),
                    Expanded(
                      flex: M2yPeerTableLayout.statusFlex,
                      child: Row(
                        children: [
                          Container(
                            width: M2yCam.durumNoktaBoyutu,
                            height: M2yCam.durumNoktaBoyutu,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                if (peer.online)
                                  BoxShadow(
                                    color: statusColor.withOpacity(0.6),
                                    blurRadius: 6,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: M2yCam.boslukXs),
                          Expanded(
                            child: Text(
                              translate(peer.online ? 'Online' : 'Offline'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: M2yCam.yaziGovde,
                                color: peer.online
                                    ? M2yCam.metin(context)
                                    : secondaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: M2yCam.boslukSm),
                    SizedBox(
                      width: M2yPeerTableLayout.actionsWidth,
                      child: widget.multiSelectionMode
                          ? Align(
                              alignment: Alignment.centerRight,
                              child: widget.actionMore,
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                _buildConnectButton(context),
                                const SizedBox(width: M2yCam.boslukXs),
                                _buildFileTransferButton(context),
                                const SizedBox(width: M2yCam.boslukXs),
                                widget.actionMore,
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
