import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../services/coach_connection_storage.dart';
import '../services/coach_connection_validator.dart';
import 'demo_cases.dart';
import 'live_radiology_client.dart';
import 'radiology_models.dart';
import 'sport_scan_strings.dart';
import 'synthetic_ankle_xray.dart';

enum ScanMode { demo, live }

class SportScanLabScreen extends StatefulWidget {
  const SportScanLabScreen({required this.onLanguageChanged, super.key});

  final ValueChanged<String> onLanguageChanged;

  @override
  State<SportScanLabScreen> createState() => _SportScanLabScreenState();
}

class _SportScanLabScreenState extends State<SportScanLabScreen> {
  static const int _maximumImageBytes = maxRadiologyImageBytes;
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _questionController = TextEditingController();
  final Map<String, Future<Uint8List>> _demoImageBytes = {};

  ScanMode _mode = ScanMode.demo;
  DemoRadiologyCase _selectedCase = demoCases.first;
  Uint8List? _uploadedImage;
  String? _uploadedFileName;
  RadiologyReading? _readingA;
  RadiologyReading? _readingB;
  CombinedReading? _combined;
  LiveComparison? _liveComparison;
  LiveQuota? _quota;
  LiveRadiologyClient? _liveClient;
  String? _endpoint;
  String? _accessToken;
  String? _errorKey;
  String? _connectionMessageKey;
  String _activeLanguage = 'nl';
  bool _questionInitialized = false;
  bool _questionEdited = false;
  bool _isComparing = false;
  bool _isPickingImage = false;
  bool _isRefreshingQuota = false;
  bool _isRestoringConnection = true;
  bool _showReference = false;
  bool _showOriginals = false;

  @override
  void initState() {
    super.initState();
    _restoreConnection();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).languageCode;
    final nextLanguage = const {'nl', 'ar'}.contains(locale) ? locale : 'nl';
    final languageChanged = _activeLanguage != nextLanguage;
    if (_questionInitialized && !languageChanged) return;
    _activeLanguage = nextLanguage;
    if (!_questionEdited || _mode == ScanMode.demo) {
      _questionController.text = SportScanStrings(
        _activeLanguage,
      ).text('questionDefault');
      _questionEdited = false;
    }
    _questionInitialized = true;
  }

  @override
  void dispose() {
    _questionController.dispose();
    _liveClient?.close();
    super.dispose();
  }

  SportScanStrings get _copy => SportScanStrings(_activeLanguage);

  void _changeLanguage(String languageCode) {
    if (!const {'nl', 'ar'}.contains(languageCode) ||
        languageCode == _activeLanguage) {
      return;
    }
    final nextCopy = SportScanStrings(languageCode);
    setState(() {
      _activeLanguage = languageCode;
      if (!_questionEdited || _mode == ScanMode.demo) {
        _questionController.text = nextCopy.text('questionDefault');
        _questionEdited = false;
      }
      if (_mode == ScanMode.demo) {
        if (_readingA != null) _readingA = _selectedCase.modelA(nextCopy);
        if (_readingB != null) _readingB = _selectedCase.modelB(nextCopy);
        if (_combined != null) _combined = _selectedCase.combined(nextCopy);
      }
    });
    widget.onLanguageChanged(languageCode);
  }

  RadiologyReading? _displayModelA(SportScanStrings copy) {
    if (_readingA == null) return null;
    return _mode == ScanMode.demo ? _selectedCase.modelA(copy) : _readingA;
  }

  RadiologyReading? _displayModelB(SportScanStrings copy) {
    if (_readingB == null) return null;
    return _mode == ScanMode.demo ? _selectedCase.modelB(copy) : _readingB;
  }

  CombinedReading? _displayCombined(SportScanStrings copy) {
    if (_combined == null) return null;
    return _mode == ScanMode.demo ? _selectedCase.combined(copy) : _combined;
  }

  Future<void> _restoreConnection() async {
    try {
      final saved = await CoachConnectionStorage.read();
      final endpoint = saved == null
          ? null
          : _normalizeRadiologyEndpoint(saved.endpoint);
      if (saved != null &&
          endpoint != null &&
          _isValidConnection(endpoint.toString(), saved.accessToken)) {
        _endpoint = endpoint.toString();
        _accessToken = saved.accessToken;
        _replaceClient(endpoint, saved.accessToken);
        if (endpoint != saved.endpoint) {
          await CoachConnectionStorage.save(
            endpoint.toString(),
            saved.accessToken,
          );
        }
        await _refreshQuota(showError: false);
      }
    } catch (_) {
      // The offline demo works when secure browser storage is unavailable.
    } finally {
      if (mounted) setState(() => _isRestoringConnection = false);
    }
  }

  bool _isValidConnection(String endpoint, String token) =>
      CoachConnectionValidator.isValidConnection(
        endpoint,
        token,
        allowInsecureLocalhost: true,
      ) &&
      !(Uri.tryParse(endpoint)?.hasQuery ?? true);

  Uri _normalizeRadiologyEndpoint(Uri endpoint) {
    final oldRoute = RegExp(r'/coach/?$');
    final mealRoute = RegExp(r'/meal-analysis/?$');
    if (oldRoute.hasMatch(endpoint.path)) {
      return endpoint.replace(
        path: endpoint.path.replaceFirst(oldRoute, '/radiology-compare'),
        query: null,
        fragment: null,
      );
    }
    if (mealRoute.hasMatch(endpoint.path)) {
      return endpoint.replace(
        path: endpoint.path.replaceFirst(mealRoute, '/radiology-compare'),
        query: null,
        fragment: null,
      );
    }
    return endpoint;
  }

  void _replaceClient(Uri endpoint, String token) {
    _liveClient?.close();
    _liveClient = LiveRadiologyClient(
      endpoint: endpoint,
      accessToken: token,
      allowInsecureLocalhost: true,
    );
  }

  Future<void> _changeMode(ScanMode mode) async {
    if (_isComparing || _mode == mode) return;
    setState(() {
      _mode = mode;
      _readingA = null;
      _readingB = null;
      _combined = null;
      _liveComparison = null;
      _showOriginals = false;
      _showReference = false;
      _errorKey = null;
      _connectionMessageKey = null;
      if (mode == ScanMode.demo) {
        _uploadedImage = null;
        _uploadedFileName = null;
        _questionController.text = _copy.text('questionDefault');
        _questionEdited = false;
      }
    });
    if (mode == ScanMode.live && _liveClient != null) {
      await _refreshQuota();
    }
  }

  void _selectCase(DemoRadiologyCase item) {
    if (_isComparing || _selectedCase.id == item.id) return;
    setState(() {
      _selectedCase = item;
      _uploadedImage = null;
      _uploadedFileName = null;
      _readingA = null;
      _readingB = null;
      _combined = null;
      _liveComparison = null;
      _showOriginals = false;
      _showReference = false;
      _errorKey = null;
    });
  }

  Future<void> _chooseImage() async {
    if (_isPickingImage || _isComparing) return;
    setState(() {
      _isPickingImage = true;
      _errorKey = null;
    });
    try {
      final file = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (file == null || !mounted) return;
      final name = file.name.trim();
      final lowerName = name.toLowerCase();
      final isJpeg = lowerName.endsWith('.jpg') || lowerName.endsWith('.jpeg');
      final isPng = lowerName.endsWith('.png');
      if (!isJpeg && !isPng) {
        setState(() => _errorKey = 'imageInvalid');
        return;
      }
      final length = await file.length();
      if (length < 1 || length > _maximumImageBytes) {
        setState(() => _errorKey = 'imageInvalid');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!_matchesImageType(bytes, isPng: isPng) ||
          bytes.lengthInBytes != length ||
          bytes.lengthInBytes > _maximumImageBytes) {
        setState(() => _errorKey = 'imageInvalid');
        return;
      }
      setState(() {
        _uploadedImage = bytes;
        _uploadedFileName = isPng ? 'teaching-image.png' : 'teaching-image.jpg';
        _readingA = null;
        _readingB = null;
        _combined = null;
        _liveComparison = null;
        _showOriginals = false;
        _showReference = false;
        _errorKey = null;
      });
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'imageInvalid');
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  bool _matchesImageType(Uint8List bytes, {required bool isPng}) {
    if (isPng) {
      const signature = [137, 80, 78, 71, 13, 10, 26, 10];
      if (bytes.length < signature.length) return false;
      for (var index = 0; index < signature.length; index++) {
        if (bytes[index] != signature[index]) return false;
      }
      return true;
    }
    return bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff;
  }

  Future<Uint8List> _currentImageBytes() {
    final uploaded = _uploadedImage;
    if (uploaded != null) return Future.value(uploaded);
    return _demoImageBytes.putIfAbsent(
      _selectedCase.id,
      () => renderSyntheticAnklePng(_selectedCase.id),
    );
  }

  Future<void> _runComparison() async {
    if (_isComparing || _isPickingImage) return;
    if (_mode == ScanMode.live && _liveClient == null) {
      setState(() => _errorKey = 'connectionRequired');
      await _configureConnection();
      return;
    }
    if (_mode == ScanMode.live && _questionController.text.trim().length < 8) {
      setState(() => _errorKey = 'questionInvalid');
      return;
    }

    setState(() {
      _isComparing = true;
      _errorKey = null;
      _connectionMessageKey = null;
      _readingA = null;
      _readingB = null;
      _combined = null;
      _liveComparison = null;
      _showOriginals = false;
      _showReference = false;
    });

    try {
      final image = await _currentImageBytes();
      if (image.isEmpty || image.lengthInBytes > _maximumImageBytes) {
        throw const LiveRadiologyException('imageInvalid');
      }
      if (_mode == ScanMode.demo) {
        await Future<void>.delayed(const Duration(milliseconds: 720));
        if (!mounted) return;
        setState(() {
          _readingA = _selectedCase.modelA(_copy);
          _readingB = _selectedCase.modelB(_copy);
          _combined = _selectedCase.combined(_copy);
        });
      } else {
        final client = _liveClient;
        if (client == null) {
          throw const LiveRadiologyException('connectionRequired');
        }
        final quota = await client.fetchQuota();
        if (!mounted) return;
        setState(() => _quota = quota);
        if (!quota.configured) {
          throw const LiveRadiologyException('serverUnavailable');
        }
        if (quota.remaining < 1) {
          throw const LiveRadiologyException('quotaEmpty');
        }
        final comparison = await client.compare(
          imageBytes: image,
          fileName: _uploadedFileName ?? 'synthetic-ankle.png',
          question: _questionController.text,
          languageCode: _activeLanguage,
        );
        if (!mounted) return;
        setState(() {
          _liveComparison = comparison;
          _quota = comparison.quota;
          _readingA = comparison.modelA;
          _readingB = comparison.modelB;
          _combined = comparison.combined;
        });
      }
    } on LiveRadiologyException catch (error) {
      if (mounted) setState(() => _errorKey = error.localizationKey);
    } on PlatformException {
      if (mounted) setState(() => _errorKey = 'modelError');
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'modelError');
    } finally {
      if (mounted) setState(() => _isComparing = false);
      if (_mode == ScanMode.live && _liveClient != null) {
        await _refreshQuota(showError: false);
      }
    }
  }

  Future<void> _refreshQuota({bool showError = true}) async {
    final client = _liveClient;
    if (client == null || _isRefreshingQuota) return;
    setState(() {
      _isRefreshingQuota = true;
      if (showError) _errorKey = null;
    });
    try {
      final quota = await client.fetchQuota();
      if (mounted) setState(() => _quota = quota);
    } on LiveRadiologyException catch (error) {
      if (mounted && showError) {
        setState(() {
          _quota = null;
          _errorKey = error.localizationKey;
        });
      }
    } catch (_) {
      if (mounted && showError) {
        setState(() {
          _quota = null;
          _errorKey = 'quotaUnavailable';
        });
      }
    } finally {
      if (mounted) setState(() => _isRefreshingQuota = false);
    }
  }

  Future<void> _configureConnection() async {
    if (_isRestoringConnection) return;
    final endpointController = TextEditingController(
      text: _endpoint ?? Uri.base.resolve('/v1/radiology-compare').toString(),
    );
    final tokenController = TextEditingController(text: _accessToken ?? '');
    String? dialogError;
    var disconnect = false;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: Text(_copy.text('connectionTitle')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _copy.text('connectionBody'),
                  style: const TextStyle(
                    height: 1.45,
                    color: Color(0xFF687787),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: endpointController,
                  maxLength: 512,
                  keyboardType: TextInputType.url,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(512),
                    FilteringTextInputFormatter.deny(
                      RegExp(r'[\s\u0000-\u001f]'),
                    ),
                  ],
                  decoration: InputDecoration(
                    labelText: _copy.text('endpointLabel'),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tokenController,
                  maxLength: 4096,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(4096),
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  decoration: InputDecoration(
                    labelText: _copy.text('tokenLabel'),
                    counterText: '',
                  ),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 8),
                  Text(dialogError!, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
          actions: [
            if (_liveClient != null)
              TextButton(
                onPressed: () {
                  disconnect = true;
                  Navigator.of(dialogContext).pop(false);
                },
                child: Text(_copy.text('disconnect')),
              ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(_copy.text('cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (!_isValidConnection(
                  endpointController.text.trim(),
                  tokenController.text,
                )) {
                  updateDialog(
                    () => dialogError = _copy.text('connectionInvalid'),
                  );
                  return;
                }
                Navigator.of(dialogContext).pop(true);
              },
              child: Text(_copy.text('connectionSave')),
            ),
          ],
        ),
      ),
    );
    final endpointText = endpointController.text.trim();
    final accessToken = tokenController.text;
    endpointController.dispose();
    tokenController.dispose();
    if (!mounted) return;
    if (disconnect) {
      _liveClient?.close();
      _liveClient = null;
      _endpoint = null;
      _accessToken = null;
      _quota = null;
      try {
        await CoachConnectionStorage.clear();
      } catch (_) {
        // The current session is disconnected even if secure storage fails.
      }
      setState(() {
        _connectionMessageKey = 'disconnected';
        _errorKey = null;
      });
      return;
    }
    if (result != true) return;

    final endpoint = Uri.parse(endpointText);
    _replaceClient(endpoint, accessToken);
    setState(() {
      _endpoint = endpointText;
      _accessToken = accessToken;
      _quota = null;
      _errorKey = null;
    });
    try {
      final quota = await _liveClient!.fetchQuota();
      await CoachConnectionStorage.save(endpointText, accessToken);
      if (mounted) {
        setState(() {
          _quota = quota;
          _connectionMessageKey = 'connectionSaved';
          _errorKey = quota.configured ? null : 'serverUnavailable';
        });
      }
    } on LiveRadiologyException catch (error) {
      if (mounted) {
        setState(() {
          _errorKey = error.localizationKey;
          _connectionMessageKey = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorKey = 'quotaUnavailable';
          _connectionMessageKey = null;
        });
      }
    }
  }

  void _clearResult() {
    setState(() {
      _readingA = null;
      _readingB = null;
      _combined = null;
      _liveComparison = null;
      _showReference = false;
      _showOriginals = false;
      _errorKey = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    if (_activeLanguage != language) {
      _activeLanguage = const {'nl', 'ar'}.contains(language) ? language : 'nl';
    }
    final copy = _copy;
    return Scaffold(
      appBar: _buildAppBar(copy),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1080;
            final content = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1480),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: constraints.maxWidth >= 740 ? 30 : 16,
                  vertical: 22,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHero(copy),
                    const SizedBox(height: 22),
                    _buildModePicker(copy),
                    const SizedBox(height: 18),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 480, child: _buildImagePanel(copy)),
                          const SizedBox(width: 18),
                          Expanded(child: _buildAnalysisPanel(copy)),
                        ],
                      )
                    else ...[
                      _buildImagePanel(copy),
                      const SizedBox(height: 18),
                      _buildAnalysisPanel(copy),
                    ],
                    const SizedBox(height: 18),
                    _buildPrivacyNotice(copy),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        copy.text('disclaimer'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF71808E),
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: Center(child: content),
            );
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(SportScanStrings copy) {
    final compact = MediaQuery.sizeOf(context).width < 520;
    return AppBar(
      toolbarHeight: 76,
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE9F0F5),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.medical_services_outlined,
              color: Color(0xFF1E4964),
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  copy.text('appName'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B2A38),
                  ),
                ),
                Text(
                  copy.text('tagline'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF748392),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (compact)
          PopupMenuButton<String>(
            initialValue: _activeLanguage,
            tooltip: copy.text('language'),
            onSelected: _changeLanguage,
            itemBuilder: (context) => const [
              PopupMenuItem<String>(value: 'nl', child: Text('Nederlands')),
              PopupMenuItem<String>(value: 'ar', child: Text('العربية')),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Row(
                children: [
                  Text(
                    _activeLanguage == 'ar' ? 'ع' : 'NL',
                    style: const TextStyle(
                      color: Color(0xFF1E4964),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Icon(Icons.expand_more_rounded, size: 18),
                ],
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 18),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment<String>(value: 'nl', label: Text('NL')),
                ButtonSegment<String>(value: 'ar', label: Text('العربية')),
              ],
              selected: {_activeLanguage},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  _changeLanguage(selection.first);
                }
              },
            ),
          ),
      ],
    );
  }

  Widget _buildHero(SportScanStrings copy) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                copy.text('educationBadge').toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF4E817E),
                  fontSize: 11,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                copy.text('heroTitle'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: const Color(0xFF172D40),
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 7),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Text(
                  copy.text('heroBody'),
                  style: const TextStyle(
                    color: Color(0xFF687887),
                    height: 1.5,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (MediaQuery.sizeOf(context).width > 760) ...[
          const SizedBox(width: 20),
          _statusBadge(
            Icons.school_outlined,
            copy.text('educationBadge'),
            background: const Color(0xFFEAF2F1),
            foreground: const Color(0xFF3D7973),
          ),
        ],
      ],
    );
  }

  Widget _buildModePicker(SportScanStrings copy) {
    return _panel(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final picker = SegmentedButton<ScanMode>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment<ScanMode>(
                value: ScanMode.demo,
                icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                label: Text(copy.text('demoMode')),
              ),
              ButtonSegment<ScanMode>(
                value: ScanMode.live,
                icon: const Icon(Icons.hub_outlined, size: 18),
                label: Text(copy.text('liveMode')),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: _isComparing
                ? null
                : (selection) => _changeMode(selection.first),
          );
          final modeNote = _mode == ScanMode.demo
              ? copy.text('demoNoCost')
              : copy.text('liveCostNotice');
          if (constraints.maxWidth >= 720) {
            return Row(
              children: [
                SizedBox(width: 330, child: picker),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    modeNote,
                    style: TextStyle(
                      color: _mode == ScanMode.demo
                          ? const Color(0xFF50867E)
                          : const Color(0xFF806631),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
                if (_mode == ScanMode.live) ...[
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _isRestoringConnection
                        ? null
                        : _configureConnection,
                    icon: const Icon(Icons.settings_ethernet_rounded, size: 17),
                    label: Text(
                      copy.text(
                        _liveClient == null
                            ? 'connectLive'
                            : 'manageConnection',
                      ),
                    ),
                  ),
                ],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              picker,
              const SizedBox(height: 10),
              Text(modeNote, style: const TextStyle(fontSize: 12, height: 1.4)),
              if (_mode == ScanMode.live) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _isRestoringConnection
                        ? null
                        : _configureConnection,
                    icon: const Icon(Icons.settings_ethernet_rounded, size: 17),
                    label: Text(
                      copy.text(
                        _liveClient == null
                            ? 'connectLive'
                            : 'manageConnection',
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildImagePanel(SportScanStrings copy) {
    final hasUpload = _uploadedImage != null;
    return _panel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  copy.text(hasUpload ? 'uploadedImage' : 'caseTitle'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF203448),
                  ),
                ),
              ),
              if (_mode == ScanMode.demo)
                _statusBadge(
                  Icons.lock_open_rounded,
                  copy.text('demoCaseReady'),
                  background: const Color(0xFFEAF3EF),
                  foreground: const Color(0xFF4C806B),
                ),
            ],
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in demoCases)
                ChoiceChip(
                  selected: !hasUpload && item.id == _selectedCase.id,
                  onSelected: _isComparing ? null : (_) => _selectCase(item),
                  label: Text(item.title(copy)),
                  selectedColor: const Color(0xFFE8F0F4),
                  side: BorderSide(
                    color: !hasUpload && item.id == _selectedCase.id
                        ? const Color(0xFF9BB8C8)
                        : const Color(0xFFDCE3E9),
                  ),
                  labelStyle: TextStyle(
                    color: !hasUpload && item.id == _selectedCase.id
                        ? const Color(0xFF1E4964)
                        : const Color(0xFF536373),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          if (_mode == ScanMode.live) ...[
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: _isPickingImage || _isComparing ? null : _chooseImage,
              icon: _isPickingImage
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: Text(
                copy.text(hasUpload ? 'replaceImage' : 'selectImage'),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 4, top: 4),
                child: Text(
                  copy.text('imageFileHint'),
                  style: const TextStyle(
                    color: Color(0xFF7C8B99),
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasUpload)
                    Image.memory(
                      _uploadedImage!,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stackTrace) =>
                          const ColoredBox(
                            color: Color(0xFF071017),
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Colors.white54,
                            ),
                          ),
                    )
                  else
                    CustomPaint(
                      painter: SyntheticAnkleXrayPainter(
                        caseId: _selectedCase.id,
                      ),
                    ),
                  PositionedDirectional(
                    start: 12,
                    top: 12,
                    child: _statusBadge(
                      Icons.biotech_outlined,
                      copy.text(hasUpload ? 'uploadedLabel' : 'syntheticLabel'),
                      background: const Color(0xDD12202A),
                      foreground: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            hasUpload
                ? copy.text('imageFileHint')
                : _selectedCase.subtitle(copy),
            style: const TextStyle(color: Color(0xFF73818E), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisPanel(SportScanStrings copy) {
    final hasReference = _uploadedImage == null;
    final hasResult = _readingA != null || _readingB != null;
    final quota = _quota;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panel(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                copy.text('questionLabel'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF203448),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _questionController,
                enabled: _mode == ScanMode.live && !_isComparing,
                minLines: 3,
                maxLines: 5,
                maxLength: 2000,
                onChanged: (_) => _questionEdited = true,
                decoration: InputDecoration(
                  hintText: copy.text('questionHint'),
                  helperText: _mode == ScanMode.demo
                      ? copy.text('demoQuestionLocked')
                      : null,
                  counterText: '',
                  alignLabelWithHint: true,
                ),
              ),
              if (_mode == ScanMode.live) ...[
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isRefreshingQuota
                            ? copy.text('quotaLoading')
                            : quota == null
                            ? copy.text('quotaUnavailable')
                            : !quota.configured
                            ? copy.text('serverUnavailable')
                            : copy.text('quotaRemaining', {
                                'count': quota.remaining,
                              }),
                        style: TextStyle(
                          color: quota != null && quota.remaining == 0
                              ? const Color(0xFFB44949)
                              : const Color(0xFF6D7D89),
                          fontSize: 12,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: copy.text('refreshQuota'),
                      onPressed: _isRefreshingQuota || _liveClient == null
                          ? null
                          : () => _refreshQuota(),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 6),
                _statusBadge(
                  Icons.bolt_rounded,
                  copy.text('demoNoCost'),
                  background: const Color(0xFFEAF3EF),
                  foreground: const Color(0xFF50867E),
                ),
              ],
              const SizedBox(height: 13),
              FilledButton.icon(
                onPressed:
                    _isComparing ||
                        _isPickingImage ||
                        (_mode == ScanMode.live &&
                            (_liveClient == null ||
                                _isRefreshingQuota ||
                                quota == null ||
                                !quota.configured ||
                                quota.remaining < 1))
                    ? null
                    : _runComparison,
                icon: _isComparing
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.compare_arrows_rounded),
                label: Text(
                  _isComparing
                      ? copy.text(
                          _mode == ScanMode.demo ? 'loadingDemo' : 'comparing',
                        )
                      : copy.text('compareAction'),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                copy.text('workingNote'),
                style: const TextStyle(
                  color: Color(0xFF778591),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (_errorKey != null) ...[
          const SizedBox(height: 12),
          _messageBanner(copy.text(_errorKey!), isError: true),
        ],
        if (_connectionMessageKey != null) ...[
          const SizedBox(height: 10),
          _messageBanner(copy.text(_connectionMessageKey!), isError: false),
        ],
        const SizedBox(height: 14),
        if (hasResult)
          _buildResultPanel(copy, hasReference: hasReference)
        else
          _panel(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Icon(Icons.forum_outlined, color: Color(0xFF648295)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    copy.text('noResult'),
                    style: const TextStyle(color: Color(0xFF72818F)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildResultPanel(
    SportScanStrings copy, {
    required bool hasReference,
  }) {
    final a = _displayModelA(copy);
    final b = _displayModelB(copy);
    final combined = _displayCombined(copy);
    final partial = (a == null) != (b == null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panel(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      partial
                          ? copy.text('partialTitle')
                          : copy.text('resultTitle'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1D3448),
                      ),
                    ),
                  ),
                  _statusBadge(
                    _mode == ScanMode.demo
                        ? Icons.bookmark_added_outlined
                        : Icons.hub_outlined,
                    copy.text(
                      _mode == ScanMode.demo
                          ? 'demoResultBadge'
                          : 'liveResultBadge',
                    ),
                    background: _mode == ScanMode.demo
                        ? const Color(0xFFEAF3EF)
                        : const Color(0xFFEAF0F6),
                    foreground: _mode == ScanMode.demo
                        ? const Color(0xFF4C806B)
                        : const Color(0xFF446982),
                  ),
                ],
              ),
              if (partial) ...[
                const SizedBox(height: 11),
                _messageBanner(
                  copy.text('partialBody', {
                    'model': a?.label ?? b?.label ?? '',
                  }),
                  isError: false,
                ),
              ],
              if (!partial && combined != null) ...[
                const SizedBox(height: 16),
                _resultSection(
                  copy.text('sharedTitle'),
                  Icons.compare_arrows_rounded,
                  combined.sharedObservations.isEmpty
                      ? [copy.text('noShared')]
                      : combined.sharedObservations,
                  accent: const Color(0xFF407E75),
                ),
                if (combined.sharedFindings.isNotEmpty) ...[
                  const SizedBox(height: 13),
                  for (final finding in combined.sharedFindings)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 8),
                      child: _findingRow(finding, copy),
                    ),
                ],
                const SizedBox(height: 13),
                _resultSection(
                  copy.text('differencesTitle'),
                  Icons.difference_outlined,
                  combined.differences.isEmpty
                      ? [copy.text('noDifferences')]
                      : combined.differences.map((item) {
                          final certainty = item.certainty;
                          final label = certainty == 'possible'
                              ? copy.text('certaintyPossible')
                              : certainty == 'likely'
                              ? copy.text('certaintyLikely')
                              : certainty == 'high'
                              ? copy.text('certaintyHigh')
                              : certainty == 'indeterminate'
                              ? copy.text('certaintyUnclear')
                              : null;
                          return '${item.modelLabel}: ${item.text}'
                              '${label == null ? '' : ' ($label)'}';
                        }).toList(),
                  accent: const Color(0xFF9B773E),
                ),
                const SizedBox(height: 13),
                _resultSection(
                  copy.text('limitsTitle'),
                  Icons.visibility_off_outlined,
                  combined.notAssessable.isEmpty
                      ? [copy.text('noLimitations')]
                      : combined.notAssessable,
                  accent: const Color(0xFF64788A),
                ),
              ],
              if (partial) ...[
                const SizedBox(height: 15),
                Text(
                  a?.originalAnswer ?? b?.originalAnswer ?? '',
                  style: const TextStyle(height: 1.5),
                ),
                const SizedBox(height: 8),
                Text(
                  copy.text('partialQuota'),
                  style: const TextStyle(
                    color: Color(0xFF73818E),
                    fontSize: 11,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _showOriginals = !_showOriginals),
                    icon: Icon(
                      _showOriginals
                          ? Icons.visibility_off_outlined
                          : Icons.article_outlined,
                      size: 18,
                    ),
                    label: Text(
                      copy.text(
                        _showOriginals ? 'closeOriginal' : 'openOriginal',
                      ),
                    ),
                  ),
                  if (hasReference)
                    FilledButton.tonalIcon(
                      onPressed: () =>
                          setState(() => _showReference = !_showReference),
                      icon: Icon(
                        _showReference
                            ? Icons.visibility_off_outlined
                            : Icons.key_outlined,
                        size: 18,
                      ),
                      label: Text(
                        copy.text(
                          _showReference ? 'referenceHide' : 'referenceReveal',
                        ),
                      ),
                    ),
                  TextButton.icon(
                    onPressed: _isComparing ? null : _clearResult,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: Text(copy.text('clear')),
                  ),
                ],
              ),
              if (_mode == ScanMode.live && _liveComparison != null) ...[
                const SizedBox(height: 7),
                Text(
                  copy.text('todayQuota', {
                    'used': _liveComparison!.quota.used,
                    'limit': _liveComparison!.quota.limit,
                  }),
                  style: const TextStyle(
                    color: Color(0xFF748290),
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_showOriginals) ...[
          const SizedBox(height: 12),
          _buildOriginalReadings(copy, a, b),
        ],
        if (_showReference && hasReference) ...[
          const SizedBox(height: 12),
          _buildReference(copy, a, b),
        ],
      ],
    );
  }

  Widget _buildOriginalReadings(
    SportScanStrings copy,
    RadiologyReading? a,
    RadiologyReading? b,
  ) {
    final wide = MediaQuery.sizeOf(context).width >= 1080;
    final cards = <Widget>[
      if (a != null) _readingCard(copy, a),
      if (b != null) _readingCard(copy, b),
    ];
    return _panel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            copy.text('originalTitle'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 12),
          if (wide && cards.length == 2)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 12),
                Expanded(child: cards[1]),
              ],
            )
          else
            ...cards.expand((card) => [card, const SizedBox(height: 10)]),
        ],
      ),
    );
  }

  Widget _readingCard(SportScanStrings copy, RadiologyReading reading) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE1E7EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reading.label,
            style: const TextStyle(
              color: Color(0xFF28445A),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 9),
          Text(reading.originalAnswer, style: const TextStyle(height: 1.5)),
          if (reading.possibleFindings.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final finding in reading.possibleFindings)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 7),
                child: _findingRow(finding, copy),
              ),
          ],
          if (reading.notAssessable.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              copy.text('limitsTitle'),
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF71808E),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            for (final limitation in reading.notAssessable)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 3),
                child: Text(
                  '• $limitation',
                  style: const TextStyle(
                    color: Color(0xFF667684),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildReference(
    SportScanStrings copy,
    RadiologyReading? a,
    RadiologyReading? b,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF2),
        border: Border.all(color: const Color(0xFFEBD8A7)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.key_rounded, color: Color(0xFF9A7438)),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    copy.text('referenceTitle'),
                    style: const TextStyle(
                      color: Color(0xFF6C5327),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              copy.text('referenceTeachingOnly'),
              style: const TextStyle(
                color: Color(0xFF806A40),
                fontSize: 12,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _selectedCase.reference(copy),
              style: const TextStyle(height: 1.55, color: Color(0xFF433A2A)),
            ),
            const SizedBox(height: 11),
            Text(
              copy.text('referenceNeverSent'),
              style: const TextStyle(
                color: Color(0xFF806A40),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              copy.text('referenceComparison'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
            const SizedBox(height: 7),
            if (a != null)
              _referenceComparisonTile(
                copy.text('referenceModelA'),
                a.originalAnswer,
              ),
            if (b != null) ...[
              const SizedBox(height: 7),
              _referenceComparisonTile(
                copy.text('referenceModelB'),
                b.originalAnswer,
              ),
            ],
            if (_combined != null) ...[
              const SizedBox(height: 7),
              _referenceComparisonTile(
                copy.text('referenceCombined'),
                _selectedCase.referenceComparison(copy),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _referenceComparisonTile(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0E5C8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF7C6333),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(fontSize: 12, height: 1.45)),
        ],
      ),
    );
  }

  Widget _findingRow(RadiologyFinding finding, SportScanStrings copy) {
    final (label, color, fill) = switch (finding.certainty) {
      'possible' => (
        copy.text('certaintyPossible'),
        const Color(0xFF936B24),
        const Color(0xFFFFF3D8),
      ),
      'likely' => (
        copy.text('certaintyLikely'),
        const Color(0xFF526F45),
        const Color(0xFFEAF3E4),
      ),
      'high' => (
        copy.text('certaintyHigh'),
        const Color(0xFF43658C),
        const Color(0xFFE7EFF8),
      ),
      _ => (
        copy.text('certaintyUnclear'),
        const Color(0xFF697887),
        const Color(0xFFEDF0F3),
      ),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsetsDirectional.only(top: 3, end: 8),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Text(finding.text, style: const TextStyle(height: 1.45)),
        ),
      ],
    );
  }

  Widget _resultSection(
    String title,
    IconData icon,
    List<String> values, {
    required Color accent,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: accent),
            const SizedBox(width: 7),
            Text(
              title,
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final value in values)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 24, bottom: 4),
            child: Text(
              '• $value',
              style: const TextStyle(
                color: Color(0xFF40515F),
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPrivacyNotice(SportScanStrings copy) {
    return _messageBanner(
      copy.text(_mode == ScanMode.live ? 'privacyWarning' : 'demoNoCost'),
      isError: false,
      icon: Icons.verified_user_outlined,
    );
  }

  Widget _panel({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE2E8ED)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F2739),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _messageBanner(
    String message, {
    required bool isError,
    IconData? icon,
  }) {
    final foreground = isError
        ? const Color(0xFF9C4141)
        : const Color(0xFF536A78);
    final background = isError
        ? const Color(0xFFFFF0EF)
        : const Color(0xFFEDF3F6);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon ?? (isError ? Icons.info_outline : Icons.shield_outlined),
            size: 18,
            color: foreground,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: foreground, fontSize: 12, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(
    IconData icon,
    String text, {
    required Color background,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: foreground, size: 14),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
