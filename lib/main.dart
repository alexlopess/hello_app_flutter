import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:open_filex/open_filex.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hello App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      //home: const MyHomePage(title: 'Hello App v1.0'),
      //home: const MyHomePage(title: 'Hello App v1.1'),
      home: const MyHomePage(title: 'Hello App v1.2'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  String _currentVersion = 'Carregando...';
  // Substitua pelo seu nome de usuário e nome do repositório no GitHub
  final String _githubUsername = 'SEU_USERNAME_GITHUB'; // Ex: 'octocat'
  final String _githubRepoName = 'SEU_REPOSITORIO_GITHUB'; // Ex: 'hello_app_flutter'

  @override
  void initState() {
    super.initState();
    _getVersion();
    _checkUpdate();
  }

  Future<void> _getVersion() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _currentVersion = packageInfo.version;
    });
  }

  Future<void> _checkUpdate() async {
    // Apenas para Android. iOS não suporta este tipo de atualização.
    if (Platform.isAndroid) {
      try {
        final response = await http.get(Uri.parse(
            'https://api.github.com/repos/$_githubUsername/$_githubRepoName/releases/latest'));

        if (response.statusCode == 200) {
          final Map<String, dynamic> release = json.decode(response.body);
          final String latestVersion = release['tag_name'].replaceFirst('v', '');
          final String? downloadUrl = release['assets']
              ?.firstWhere((asset) => asset['name'].endsWith('.apk'),
                  orElse: () => null)?['browser_download_url'];

          PackageInfo packageInfo = await PackageInfo.fromPlatform();
          final String currentVersion = packageInfo.version;

          // Comparar versões (simplificado para este exemplo)
          // Uma comparação mais robusta pode ser necessária para versões como '1.0.0-beta' vs '1.0.0'
          if (downloadUrl != null && _isNewVersion(latestVersion, currentVersion)) {
            _showUpdateDialog(latestVersion, downloadUrl);
          }
        } else {
          // Lidar com erros da API, ex: rate limit, repositório não encontrado
          print('Erro ao buscar releases do GitHub: ${response.statusCode}');
        }
      } catch (e) {
        print('Erro ao verificar atualização: $e');
      }
    }
  }

  bool _isNewVersion(String latest, String current) {
    List<int> latestParts = latest.split('.').map(int.parse).toList();
    List<int> currentParts = current.split('.').map(int.parse).toList();

    for (int i = 0; i < latestParts.length; i++) {
      if (i >= currentParts.length || latestParts[i] > currentParts[i]) {
        return true;
      }
      if (latestParts[i] < currentParts[i]) {
        return false;
      }
    }
    return false; // Mesma versão
  }


  void _showUpdateDialog(String latestVersion, String downloadUrl) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Nova Atualização Disponível'),
          content: Text('Uma nova versão ($latestVersion) está disponível. Deseja atualizar?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Agora não'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Atualizar'),
              onPressed: () {
                Navigator.of(context).pop();
                _downloadAndInstallApk(downloadUrl);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _downloadAndInstallApk(String downloadUrl) async {
    try {
      // 1. Solicitar permissão de armazenamento
      var status = await Permission.storage.request();
      if (status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Baixando atualização...')),
        );

        // 2. Obter diretório de download
        Directory? externalStorageDirectory = await getExternalStorageDirectory();
        if (externalStorageDirectory == null) {
          throw Exception('Não foi possível obter o diretório de armazenamento externo.');
        }

        String fileName = 'hello_app_v${_githubRepoName}_${DateTime.now().millisecondsSinceEpoch}.apk';
        String filePath = '${externalStorageDirectory.path}/$fileName';

        // 3. Baixar o APK
        final response = await http.get(Uri.parse(downloadUrl));
        if (response.statusCode == 200) {
          final File file = File(filePath);
          await file.writeAsBytes(response.bodyBytes);

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Download concluído. Iniciando instalação...')),
          );

          // 4. Instalar o APK
          // Certifique-se de que o FileProvider está configurado corretamente no AndroidManifest.xml
          // e o "authorities" corresponde ao "YOUR_PACKAGE_NAME.fileprovider"
          await OpenFilex.open(filePath);

        } else {
          throw Exception('Falha ao baixar o APK: ${response.statusCode}');
        }
      } else {
        // Permissão negada
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissão de armazenamento negada. Não foi possível baixar a atualização.')),
        );
      }
    } catch (e) {
      print('Erro ao baixar e instalar APK: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro na atualização: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text(
              'Olá Mundo!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            // Text(
            //   'Versão atual: $_currentVersion',
            //   style: const TextStyle(fontSize: 16),
            // ),
            Text(
              'Versão atual: 1.2.0', // Este texto agora indica v1.2
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _checkUpdate(),
              child: const Text('Verificar Atualizações'),
            ),
          ],
        ),
      ),
    );
  }
}