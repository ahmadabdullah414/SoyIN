import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';

class AdminAnnouncementsScreen extends StatefulWidget {
  const AdminAnnouncementsScreen({super.key});

  @override
  State<AdminAnnouncementsScreen> createState() =>
      _AdminAnnouncementsScreenState();
}

class _AdminAnnouncementsScreenState extends State<AdminAnnouncementsScreen> {
  final _fs = FirestoreService();
  final _textCtrl = TextEditingController();
  final _linkCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _isImportant = false;
  bool _sending = false;

  @override
  void dispose() {
    _textCtrl.dispose();
    _linkCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _sending = true);
    try {
      await _fs.sendAnnouncement(
        text: text,
        link: _linkCtrl.text.trim().isEmpty ? null : _linkCtrl.text.trim(),
        isImportant: _isImportant,
      );
      _textCtrl.clear();
      _linkCtrl.clear();
      setState(() {
        _isImportant = false;
        _sending = false;
      });
      _scrollToBottom();
    } catch (e) {
      setState(() => _sending = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showEditSheet(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final editText = TextEditingController(text: data['text'] ?? '');
    final editLink = TextEditingController(text: data['link'] ?? '');
    bool editImportant = data['isImportant'] as bool? ?? false;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Editar anuncio',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 16),
              _inputField(
                controller: editText,
                hint: 'Texto del anuncio…',
                maxLines: 4,
              ),
              const SizedBox(height: 10),
              _inputField(
                controller: editLink,
                hint: 'Enlace (opcional, ej. https://…)',
                maxLines: 1,
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  StatefulBuilder(
                    builder: (_, setSwitch) => Switch(
                      value: editImportant,
                      onChanged: (v) {
                        setSwitch(() => editImportant = v);
                        setLocal(() => editImportant = v);
                      },
                      activeColor: AppColors.lime,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Marcar como importante',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontFamily: 'Manrope',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final t = editText.text.trim();
                          if (t.isEmpty) return;
                          setLocal(() => saving = true);
                          try {
                            await _fs.updateAnnouncement(
                              id: doc.id,
                              text: t,
                              link: editLink.text.trim().isEmpty
                                  ? null
                                  : editLink.text.trim(),
                              isImportant: editImportant,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                          } catch (e) {
                            setLocal(() => saving = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: AppColors.bgDark,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.bgDark))
                      : const Text(
                          'Guardar cambios',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Manrope'),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Eliminar anuncio',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontFamily: 'Manrope')),
        content: const Text('Esto eliminará el anuncio para todos los usuarios.',
            style: TextStyle(
                color: AppColors.textSecondary, fontFamily: 'Manrope')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar',
                style: TextStyle(
                    color: AppColors.textMuted, fontFamily: 'Manrope')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Eliminar',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Manrope')),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _fs.deleteAnnouncement(id);
    }
  }

  String _formatTime(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate();
    return DateFormat('MMM d · h:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          children: [
            // Title
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Text(
                'Anuncios',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
            ),

            // Chat list
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _fs.watchAnnouncementsAsc(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.lime));
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'Aún no hay anuncios.\nEnvía el primero abajo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontFamily: 'Manrope',
                        ),
                      ),
                    );
                  }
                  // Auto-scroll when new messages arrive
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _scrollToBottom());

                  return ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    itemCount: docs.length,
                    itemBuilder: (_, i) => _buildBubble(docs[i]),
                  );
                },
              ),
            ),

            // Input area
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildBubble(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final text = data['text'] as String? ?? '';
    final link = data['link'] as String? ?? '';
    final isImportant = data['isImportant'] as bool? ?? false;
    final ts = data['createdAt'] as Timestamp?;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isImportant
            ? AppColors.lime.withOpacity(0.12)
            : AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isImportant ? AppColors.lime : AppColors.border,
          width: isImportant ? 1.2 : 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Important badge
          if (isImportant) ...[
            Row(
              children: [
                const Icon(Icons.priority_high_rounded,
                    color: AppColors.lime, size: 16),
                const SizedBox(width: 4),
                const Text(
                  'IMPORTANTE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.lime,
                    letterSpacing: 0.5,
                    fontFamily: 'Manrope',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          // Message text
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              fontFamily: 'Manrope',
              height: 1.4,
            ),
          ),
          // Clickable link
          if (link.isNotEmpty) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () async {
                final uri = Uri.tryParse(link);
                if (uri != null && await canLaunchUrl(uri)) {
                  await launchUrl(uri,
                      mode: LaunchMode.externalApplication);
                }
              },
              child: Text(
                link,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.lime,
                  decoration: TextDecoration.underline,
                  fontFamily: 'Manrope',
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          // Footer: time + actions
          Row(
            children: [
              Text(
                _formatTime(ts),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontFamily: 'Manrope',
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _showEditSheet(doc),
                child: const Icon(Icons.edit_outlined,
                    color: AppColors.textMuted, size: 18),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () => _delete(doc.id),
                child: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.error, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: AppColors.bgCard,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Optional link field
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _linkCtrl.text.isNotEmpty || false
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _inputField(
                      controller: _linkCtrl,
                      hint: 'https://…',
                      maxLines: 1,
                      keyboardType: TextInputType.url,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Important toggle
              GestureDetector(
                onTap: () => setState(() => _isImportant = !_isImportant),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _isImportant
                        ? AppColors.lime.withOpacity(0.2)
                        : AppColors.bgDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _isImportant
                          ? AppColors.lime
                          : AppColors.border,
                    ),
                  ),
                  child: Icon(
                    Icons.priority_high_rounded,
                    color: _isImportant
                        ? AppColors.lime
                        : AppColors.textMuted,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Link icon
              GestureDetector(
                onTap: () {
                  setState(() {});
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: AppColors.bgCard,
                    isScrollControlled: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    builder: (ctx) => Padding(
                      padding: EdgeInsets.only(
                        left: 20,
                        right: 20,
                        top: 20,
                        bottom:
                            MediaQuery.of(ctx).viewInsets.bottom + 20,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Agregar enlace',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              fontFamily: 'Manrope',
                            ),
                          ),
                          const SizedBox(height: 12),
                          _inputField(
                            controller: _linkCtrl,
                            hint: 'https://example.com',
                            maxLines: 1,
                            keyboardType: TextInputType.url,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                setState(() {});
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.lime,
                                foregroundColor: AppColors.bgDark,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(12)),
                              ),
                              child: const Text('Listo',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Manrope')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _linkCtrl.text.isNotEmpty
                        ? AppColors.lime.withOpacity(0.2)
                        : AppColors.bgDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _linkCtrl.text.isNotEmpty
                          ? AppColors.lime
                          : AppColors.border,
                    ),
                  ),
                  child: Icon(
                    Icons.link_rounded,
                    color: _linkCtrl.text.isNotEmpty
                        ? AppColors.lime
                        : AppColors.textMuted,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Text input
              Expanded(
                child: TextField(
                  controller: _textCtrl,
                  maxLines: 4,
                  minLines: 1,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontFamily: 'Manrope',
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Escribe un anuncio…',
                    hintStyle: const TextStyle(
                      color: AppColors.textMuted,
                      fontFamily: 'Manrope',
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: AppColors.bgDark,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.border)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppColors.lime, width: 1.5)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Send button
              GestureDetector(
                onTap: _sending ? null : _send,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _sending
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.bgDark),
                        )
                      : const Icon(Icons.send_rounded,
                          color: AppColors.bgDark, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      minLines: 1,
      keyboardType: keyboardType,
      style: const TextStyle(
          color: AppColors.textPrimary, fontFamily: 'Manrope', fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
            color: AppColors.textMuted, fontFamily: 'Manrope', fontSize: 14),
        filled: true,
        fillColor: AppColors.bgDark,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.lime, width: 1.5)),
      ),
    );
  }
}
