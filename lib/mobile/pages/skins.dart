import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:mobile_wash_control/utils/file_bytes.dart';
import 'package:mobile_wash_control/utils/utils.dart';
import 'package:mobile_wash_control/utils/download.dart' as dl;

import '../../entity/entity.dart';
import '../../entity/vo/page_args_codes.dart';
import '../../repository/repository.dart';
import '../widgets/common/washNavigationDrawer.dart';

class SkinsPage extends StatefulWidget {
  const SkinsPage({Key? key}) : super(key: key);

  @override
  State<SkinsPage> createState() => _SkinsPageState();
}

class _SkinsPageState extends State<SkinsPage> {
  List<SkinInfo>? _skins;
  bool _loading = false;
  Uint8List? _washLogo;
  bool _washLogoLoaded = false;
  bool _washLogoBusy = false;

  static const int _washLogoMaxBytes = 2 * 1024 * 1024;

  Future<void> _loadWashLogo(Repository repository) async {
    final bytes = await repository.getWashLogo(context: context);
    if (!mounted) return;
    setState(() {
      _washLogo = bytes.isEmpty ? null : Uint8List.fromList(bytes);
      _washLogoLoaded = true;
    });
  }

  Future<void> _uploadWashLogo(Repository repository) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['png'],
    );
    if (file == null) return;
    final bytes = await readPickedFileBytes(file);
    if (bytes == null || !mounted) return;
    final isPng = bytes.length > 8 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
    if (!isPng || bytes.length > _washLogoMaxBytes) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('wash_logo_bad_file'))),
      );
      return;
    }
    setState(() => _washLogoBusy = true);
    try {
      if (await repository.uploadWashLogo(bytes, context: context)) {
        await _loadWashLogo(repository);
      }
    } finally {
      if (mounted) setState(() => _washLogoBusy = false);
    }
  }

  Future<void> _deleteWashLogo(Repository repository) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(context.tr('delete')),
          content: Text("${context.tr('wash_logo')}?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.tr('delete')),
            ),
          ],
        );
      },
    );
    if (confirm != true || !mounted) return;
    setState(() => _washLogoBusy = true);
    try {
      if (await repository.deleteWashLogo(context: context)) {
        await _loadWashLogo(repository);
      }
    } finally {
      if (mounted) setState(() => _washLogoBusy = false);
    }
  }

  Widget _washLogoCard(Repository repository, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('wash_logo'), style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(context.tr('wash_logo_hint'), style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            Container(
              height: 80,
              width: double.infinity,
              alignment: Alignment.center,
              color: Colors.black12,
              child: !_washLogoLoaded
                  ? const CircularProgressIndicator()
                  : _washLogo == null
                      ? Text(context.tr('wash_logo_none'))
                      : Image.memory(_washLogo!, fit: BoxFit.contain),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.upload),
                  label: Text(context.tr('wash_logo_upload')),
                  onPressed: _washLogoBusy ? null : () => _uploadWashLogo(repository),
                ),
                if (_washLogo != null)
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: Text(context.tr('delete')),
                    onPressed: _washLogoBusy ? null : () => _deleteWashLogo(repository),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadSkins(Repository repository) async {
    setState(() {
      _loading = true;
    });
    try {
      final skins = await repository.listSkins(context: context);
      setState(() {
        _skins = skins;
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _uploadSkin(Repository repository) async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(context.tr('skins')),
          content: TextField(
            controller: nameController,
            decoration: InputDecoration(
              labelText: context.tr('name'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, nameController.text.trim()),
              child: Text("OK"),
            ),
          ],
        );
      },
    );

    if (name == null || name.isEmpty) return;

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );

    if (file == null) return;

    final bytes = await readPickedFileBytes(file);
    if (bytes == null) return;

    await repository.uploadSkin(name, bytes, context: context);
    await _loadSkins(repository);
  }

  Future<void> _deleteSkin(Repository repository, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(context.tr('delete')),
          content: Text("$name?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.tr('delete')),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    await repository.deleteSkin(name, context: context);
    await _loadSkins(repository);
  }

  Future<void> _downloadSkin(Repository repository, String name) async {
    final bytes = await repository.downloadSkin(name, context: context);
    if (bytes.isEmpty) return;
    await dl.downloadBytes(Uint8List.fromList(bytes), '$name.zip');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("'$name.zip' downloaded")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialArgs = ModalRoute.of(context)?.settings.arguments;

    if (!isArgsValid(initialArgs, context)) {
      return const SizedBox.shrink();
    }

    var args = initialArgs as Map<PageArgCode, dynamic>;
    final Repository repository = args[PageArgCode.repository];

    if (_skins == null && !_loading) {
      _loadSkins(repository);
    }
    if (!_washLogoLoaded && !_washLogoBusy) {
      _washLogoBusy = true;
      _loadWashLogo(repository).whenComplete(() {
        if (mounted) setState(() => _washLogoBusy = false);
      });
    }

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('skins')),
      ),
      drawer: WashNavigationDrawer(
        selected: SelectedPage.Skins,
        repository: repository,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _uploadSkin(repository),
        child: Icon(Icons.upload),
      ),
      body: _loading && _skins == null
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
                  // 0 - логотип мойки, дальше скины (или "нет данных")
                  itemCount: 1 + ((_skins == null || _skins!.isEmpty) ? 1 : _skins!.length),
                  physics: ClampingScrollPhysics(),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _washLogoCard(repository, theme);
                    }
                    if (_skins == null || _skins!.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            context.tr('no_data'),
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      );
                    }
                    final skin = _skins![index - 1];
                    return Card(
                      child: ListTile(
                        title: Text(
                          skin.name,
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: skin.label != null ? Text(skin.label!) : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(Icons.download),
                              onPressed: () => _downloadSkin(repository, skin.name),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _deleteSkin(repository, skin.name),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.pushNamed(context, '/mobile/skins/edit', arguments: {
                            PageArgCode.repository: repository,
                            PageArgCode.skinName: skin.name,
                          });
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
