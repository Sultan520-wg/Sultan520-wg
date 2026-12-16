import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'app_localizations.dart';
import 'models/fitness_profile.dart';
import 'models/nutrition_targets.dart';
import 'models/workout_context.dart';
import 'services/coach_connection_storage.dart';
import 'services/coach_connection_validator.dart';
import 'services/health_service.dart';
import 'theme/app_theme.dart';

/// One turn in the current coach conversation.
///
/// Chat content is kept in memory for this screen session. When a live backend
/// is injected, the provider receives the complete conversation history.
@immutable
class CoachMessage {
  const CoachMessage({
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final CoachMessageRole role;
  final String content;
  final DateTime createdAt;

  Map<String, Object> toJson() => {'role': role.name, 'content': content};
}

enum CoachMessageRole { user, assistant }

/// Current profile, nutrition and workout data used to personalize a reply.
@immutable
class CoachPromptContext {
  const CoachPromptContext({
    required this.profile,
    required this.intake,
    required this.remainingCalories,
    required this.healthSnapshot,
    required this.workout,
  });

  final FitnessProfile? profile;
  final NutritionIntake intake;
  final int remainingCalories;
  final HealthSnapshot healthSnapshot;
  final WorkoutCoachContext workout;

  Map<String, Object?> toJson() => {
    'profile': profile == null
        ? null
        : {
            'goal': profile!.goal.name,
            'sex': profile!.sex.name,
            'age': profile!.age,
            'weightKg': profile!.weightKg,
            'heightCm': profile!.heightCm,
            'activityLevel': profile!.activityLevel.name,
          },
    'nutrition': {
      'remainingCalories': remainingCalories.clamp(0, 100000),
      'consumedCalories': intake.calories.clamp(0, 100000),
      'proteinGrams': intake.proteinGrams.clamp(0, 100000),
      'carbohydrateGrams': intake.carbohydrateGrams.clamp(0, 100000),
      'fatGrams': intake.fatGrams.clamp(0, 100000),
    },
    'workout': workout.toJson(),
    'recovery': {
      'sleepDurationMinutes': healthSnapshot.sleepDurationMinutes,
      'sleepQualityIndex': healthSnapshot.sleepQualityIndex,
      'sleepRecoveryState': healthSnapshot.sleepRecoveryState.name,
    },
  };

  String systemInstruction(String languageCode) {
    final language = switch (languageCode) {
      'nl' => 'Dutch',
      'ar' => 'Arabic',
      _ => 'English',
    };
    return 'You are a thoughtful, practical fitness and nutrition coach. '
        'Answer in $language. Use the supplied profile, today\'s remaining '
        'calories, nutrition intake, and completed workout sets when relevant. '
        'Do not invent missing measurements, diagnose conditions, or recommend '
        'unsafe rapid weight changes. Notice explicit signs of fatigue, stress, '
        'or low motivation and respond with a supportive tone; use a more direct '
        'motivational tone only when the user asks for it. Do not infer a mental '
        'health condition from writing style. Keep advice clear and personalized. '
        'Use the separate context object in this request as factual background.';
  }
}

/// Implement this interface with a server-backed coach to enable live AI.
/// Never put a Gemini/OpenAI secret in the Flutter app; use a short-lived
/// app-session token and a trusted HTTPS backend instead.
abstract interface class CoachReplyProvider {
  Future<String> generateReply({
    required List<CoachMessage> history,
    required String languageCode,
    required CoachPromptContext context,
  });
}

/// HTTPS-only adapter for a trusted application backend.
///
/// The backend contract is POST JSON `{language, systemInstruction, context,
/// messages}` and returns JSON `{reply: "..."}`. The token callback obtains a
/// short-lived token
/// from the app's authenticated session, never from a compiled-in API key.
class SecureCoachHttpProvider implements CoachReplyProvider {
  SecureCoachHttpProvider({
    required Uri endpoint,
    required Future<String?> Function() accessToken,
    http.Client? client,
    bool allowInsecureLocalhost = false,
  }) : _endpoint = endpoint,
       _accessToken = accessToken,
       _client = client ?? http.Client(),
       _ownsClient = client == null {
    final localDevelopmentEndpoint =
        allowInsecureLocalhost &&
        _endpoint.scheme == 'http' &&
        const {'localhost', '127.0.0.1', '::1'}.contains(_endpoint.host);
    if ((_endpoint.scheme != 'https' && !localDevelopmentEndpoint) ||
        _endpoint.host.isEmpty ||
        _endpoint.userInfo.isNotEmpty ||
        _endpoint.hasFragment) {
      throw ArgumentError.value(endpoint, 'endpoint', 'HTTPS is required.');
    }
  }

  final Uri _endpoint;
  final Future<String?> Function() _accessToken;
  final http.Client _client;
  final bool _ownsClient;

  @override
  Future<String> generateReply({
    required List<CoachMessage> history,
    required String languageCode,
    required CoachPromptContext context,
  }) async {
    if (history.isEmpty || history.length > 200) {
      throw const FormatException('Invalid conversation history.');
    }
    final normalizedLanguage =
        const {'ar', 'en', 'nl', 'de', 'fr', 'es'}.contains(languageCode)
        ? languageCode
        : 'en';
    var characterCount = 0;
    for (final message in history) {
      if (message.content.isEmpty || message.content.length > 4000) {
        throw const FormatException('Invalid conversation message.');
      }
      characterCount += message.content.length;
      if (characterCount > 64000) {
        throw const FormatException('Conversation is too large.');
      }
    }

    final token = await _accessToken();
    if (token == null || !CoachConnectionValidator.isValidToken(token)) {
      throw const FormatException('An authenticated session is required.');
    }

    final payload = jsonEncode({
      'language': normalizedLanguage,
      'systemInstruction': context.systemInstruction(normalizedLanguage),
      'context': context.toJson(),
      'messages': history.map((message) => message.toJson()).toList(),
    });
    if (utf8.encode(payload).length > 65536) {
      throw const FormatException('Coach request is too large.');
    }

    final request = http.Request('POST', _endpoint)
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
        'Authorization': 'Bearer ${token.trim()}',
      })
      ..body = payload;

    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errorBody = await _readResponseText(response);
      final detail = _publicErrorMessage(errorBody);
      throw FormatException(
        detail ?? 'Coach service returned HTTP ${response.statusCode}.',
      );
    }

    final bytes = BytesBuilder(copy: false);
    var receivedBytes = 0;
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 30),
    )) {
      receivedBytes += chunk.length;
      if (receivedBytes > 65536) {
        throw const FormatException('The coach response is too large.');
      }
      bytes.add(chunk);
    }
    final decoded = jsonDecode(utf8.decode(bytes.takeBytes()));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid coach response.');
    }
    final reply = decoded['reply'];
    if (reply is! String ||
        reply.trim().isEmpty ||
        reply.trim().length > 4000 ||
        reply.runes.any((rune) => rune == 0 || rune == 127)) {
      throw const FormatException('Invalid coach response.');
    }
    return reply.trim();
  }

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<String> _readResponseText(http.StreamedResponse response) async {
    final bytes = BytesBuilder(copy: false);
    var receivedBytes = 0;
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 10),
    )) {
      receivedBytes += chunk.length;
      if (receivedBytes > 4096) break;
      bytes.add(chunk);
    }
    return utf8.decode(bytes.takeBytes(), allowMalformed: true);
  }

  String? _publicErrorMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is String &&
            error.trim().isNotEmpty &&
            error.trim().length <= 240 &&
            error.runes.every((rune) => rune >= 32 && rune != 127)) {
          return error.trim();
        }
      }
    } catch (_) {
      // Ignore unstructured backend error responses.
    }
    return null;
  }
}

/// Gemini connection through a trusted HTTPS proxy. The proxy owns the Google
/// API key; only the user's short-lived app session reaches this client.
class GeminiCoachHttpProvider extends SecureCoachHttpProvider {
  GeminiCoachHttpProvider({
    required super.endpoint,
    required super.accessToken,
    super.client,
    super.allowInsecureLocalhost,
  });
}

class AiCoachScreen extends StatefulWidget {
  const AiCoachScreen({
    required this.profile,
    required this.intake,
    required this.remainingCalories,
    required this.healthSnapshot,
    required this.workoutContext,
    this.replyProvider,
    super.key,
  });

  final FitnessProfile? profile;
  final NutritionIntake intake;
  final int remainingCalories;
  final HealthSnapshot healthSnapshot;
  final WorkoutCoachContext workoutContext;

  /// Inject a trusted backend provider to turn on live coaching. Gemini keys
  /// belong on that backend and must never be compiled into the app.
  final CoachReplyProvider? replyProvider;

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  static const int _maxMessageLength = 2000;
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<CoachMessage> _history = <CoachMessage>[];
  CoachReplyProvider? _configuredProvider;
  String? _configuredEndpoint;
  String? _configuredToken;
  bool _isThinking = false;
  bool _loadingConnection = true;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _restoreConnection();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    final provider = _configuredProvider;
    if (provider is SecureCoachHttpProvider) provider.close();
    super.dispose();
  }

  Future<void> _restoreConnection() async {
    try {
      final connection = await CoachConnectionStorage.read();
      if (connection != null &&
          _isValidConnection(
            connection.endpoint.toString(),
            connection.accessToken,
          )) {
        await _setConnection(
          connection.endpoint.toString(),
          connection.accessToken,
          persist: false,
        );
      }
    } catch (_) {
      // Secure storage can be unavailable in an insecure browser context.
      // The user can still configure the connection for this session.
    } finally {
      if (mounted) setState(() => _loadingConnection = false);
    }
  }

  bool _isValidConnection(String endpointText, String token) {
    return CoachConnectionValidator.isValidConnection(
      endpointText,
      token,
      allowInsecureLocalhost: true,
    );
  }

  Future<void> _setConnection(
    String endpointText,
    String token, {
    required bool persist,
  }) async {
    final endpoint = Uri.parse(endpointText);
    final previous = _configuredProvider;
    if (previous is SecureCoachHttpProvider) previous.close();
    _configuredProvider = GeminiCoachHttpProvider(
      endpoint: endpoint,
      accessToken: () async => token,
      allowInsecureLocalhost: true,
    );
    _configuredEndpoint = endpointText;
    _configuredToken = token;
    if (persist) {
      try {
        await CoachConnectionStorage.save(endpointText, token);
      } catch (_) {
        if (mounted) {
          setState(
            () => _validationError = AppLocalizations.of(
              context,
            ).text('coachStorageUnavailable'),
          );
        }
      }
    }
    if (mounted) setState(() => _validationError = null);
  }

  Future<void> _configureConnection() async {
    if (_loadingConnection) return;
    final defaultEndpoint = Uri.base.resolve('/v1/coach').toString();
    final endpointController = TextEditingController(
      text: _configuredEndpoint ?? defaultEndpoint,
    );
    final tokenController = TextEditingController(text: _configuredToken ?? '');
    String? formError;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: Text(AppLocalizations.of(context).text('coachConnectTitle')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).text('coachConnectDescription'),
                  style: const TextStyle(color: AppColors.muted, height: 1.45),
                ),
                const SizedBox(height: 16),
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
                    labelText: AppLocalizations.of(
                      context,
                    ).text('coachEndpoint'),
                    hintText: 'https://your-server.example/v1/coach',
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
                    labelText: AppLocalizations.of(
                      context,
                    ).text('coachAccessToken'),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppLocalizations.of(context).text('coachApiKeyNotice'),
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                if (formError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    formError!,
                    style: const TextStyle(color: AppColors.coral),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (_configuredProvider != null)
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(
                  AppLocalizations.of(context).text('coachDisconnect'),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppLocalizations.of(context).text('cancel')),
            ),
            FilledButton(
              onPressed: () {
                final endpoint = endpointController.text.trim();
                final token = tokenController.text;
                if (!_isValidConnection(endpoint, token)) {
                  updateDialog(
                    () => formError = AppLocalizations.of(
                      context,
                    ).text('coachConnectionInvalid'),
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: Text(
                AppLocalizations.of(context).text('coachConnectAction'),
              ),
            ),
          ],
        ),
      ),
    );
    final endpointText = endpointController.text.trim();
    final accessToken = tokenController.text;
    endpointController.dispose();
    tokenController.dispose();
    if (!mounted || saved == null) return;
    if (!saved) {
      final provider = _configuredProvider;
      if (provider is SecureCoachHttpProvider) provider.close();
      _configuredProvider = null;
      _configuredEndpoint = null;
      _configuredToken = null;
      try {
        await CoachConnectionStorage.clear();
        setState(() => _validationError = null);
      } catch (_) {
        if (mounted) {
          setState(
            () => _validationError = AppLocalizations.of(
              context,
            ).text('coachStorageUnavailable'),
          );
        }
      }
      return;
    }
    await _setConnection(endpointText, accessToken, persist: true);
  }

  bool _isValidMessage(String value) {
    final trimmed = value.trim();
    return trimmed.isNotEmpty &&
        trimmed.length <= _maxMessageLength &&
        trimmed.runes.every(
          (rune) => rune == 9 || rune == 10 || rune == 13 || rune >= 32,
        );
  }

  Future<void> _retryLastMessage() async {
    if (_history.isEmpty ||
        _history.last.role != CoachMessageRole.user ||
        (widget.replyProvider ?? _configuredProvider) == null) {
      return;
    }
    await _sendMessage(suggestedMessage: _history.last.content, retry: true);
  }

  Future<void> _sendMessage({
    String? suggestedMessage,
    bool retry = false,
  }) async {
    if (_isThinking) return;
    final provider = widget.replyProvider ?? _configuredProvider;
    if (provider == null) {
      await _configureConnection();
      return;
    }
    final raw = suggestedMessage ?? _inputController.text;
    final message = raw.trim();
    if (!_isValidMessage(message)) {
      if (!mounted) return;
      setState(
        () => _validationError = AppLocalizations.of(
          context,
        ).text(message.isEmpty ? 'coachEmptyError' : 'coachLengthError'),
      );
      return;
    }
    if (!retry && _history.length >= 200) {
      setState(
        () => _validationError = AppLocalizations.of(
          context,
        ).text('coachHistoryLimit'),
      );
      return;
    }

    final nextHistory = List<CoachMessage>.of(_history);
    if (!retry) {
      nextHistory.add(
        CoachMessage(
          role: CoachMessageRole.user,
          content: message,
          createdAt: DateTime.now(),
        ),
      );
    }
    setState(() {
      if (!retry) _history.add(nextHistory.last);
      _inputController.clear();
      _validationError = null;
      _isThinking = true;
    });
    _scrollToBottom();

    try {
      final locale = Localizations.localeOf(context).languageCode;
      final reply = await provider.generateReply(
        history: List<CoachMessage>.unmodifiable(nextHistory),
        languageCode: locale,
        context: CoachPromptContext(
          profile: widget.profile,
          intake: widget.intake,
          remainingCalories: widget.remainingCalories,
          healthSnapshot: widget.healthSnapshot,
          workout: widget.workoutContext,
        ),
      );
      if (!mounted) return;
      final safeReply = reply.trim();
      if (safeReply.isEmpty || safeReply.length > 4000) {
        throw const FormatException('Invalid coach response.');
      }
      setState(() {
        _history.add(
          CoachMessage(
            role: CoachMessageRole.assistant,
            content: safeReply,
            createdAt: DateTime.now(),
          ),
        );
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _validationError =
            '${AppLocalizations.of(context).text('coachRequestError')} ${error.message}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _validationError = AppLocalizations.of(
          context,
        ).text('coachRequestError'),
      );
    } finally {
      if (mounted) {
        setState(() => _isThinking = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final padding = width >= 900 ? 36.0 : 18.0;
    return Column(
      children: [
        if (_history.isNotEmpty)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(padding, 8, padding, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.text('navCoach'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextButton.icon(
                  onPressed: _isThinking
                      ? null
                      : () => setState(() {
                          _history.clear();
                          _validationError = null;
                        }),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.text('coachNewChat')),
                ),
              ],
            ),
          ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: _history.isEmpty
                  ? _buildWelcome(context, l10n, padding)
                  : ListView.builder(
                      controller: _scrollController,
                      padding: EdgeInsets.fromLTRB(padding, 24, padding, 18),
                      itemCount: _history.length + (_isThinking ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= _history.length) {
                          return const _TypingIndicator();
                        }
                        return _MessageBubble(message: _history[index]);
                      },
                    ),
            ),
          ),
        ),
        _Composer(
          controller: _inputController,
          isThinking: _isThinking,
          validationError: _validationError,
          padding: padding,
          onChanged: () {
            if (_validationError != null) {
              setState(() => _validationError = null);
            }
          },
          onSend: () => _sendMessage(),
          onConfigure: _configureConnection,
          onRetry: _retryLastMessage,
          canRetry:
              _validationError != null &&
              _history.isNotEmpty &&
              _history.last.role == CoachMessageRole.user,
          connectionConfigured:
              widget.replyProvider != null || _configuredProvider != null,
        ),
      ],
    );
  }

  Widget _buildWelcome(
    BuildContext context,
    AppLocalizations l10n,
    double padding,
  ) {
    final prompts = <String>[
      l10n.text('coachPromptWeight'),
      l10n.text('coachPromptProtein'),
      l10n.text('coachPromptSoreness'),
      l10n.text('coachPromptMandi'),
      l10n.text('coachPromptCheatMeal'),
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(padding, 30, padding, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.line),
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [AppColors.surface, Color(0xFF242421)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.softTeal.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.softTeal,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.text('coachEyebrow'),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.gold,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                l10n.text('coachHeadline'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.text('coachWelcomeBody'),
                style: const TextStyle(color: AppColors.muted, height: 1.55),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.text('coachPrivacyNotice'),
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Text(
          l10n.text('coachPromptsTitle'),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        _ConnectionCard(
          configured:
              widget.replyProvider != null || _configuredProvider != null,
          loading: _loadingConnection,
          onPressed: _configureConnection,
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final prompt in prompts)
              ActionChip(
                onPressed: _isThinking
                    ? null
                    : () => _sendMessage(suggestedMessage: prompt),
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                label: Text(prompt),
              ),
          ],
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final CoachMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == CoachMessageRole.user;
    return Align(
      alignment: isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width < 600 ? 310 : 620,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
          decoration: BoxDecoration(
            color: isUser ? AppColors.surface : const Color(0xFF242428),
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(18),
              topEnd: const Radius.circular(18),
              bottomStart: Radius.circular(isUser ? 18 : 5),
              bottomEnd: Radius.circular(isUser ? 5 : 18),
            ),
            border: Border.all(
              color: isUser
                  ? AppColors.line
                  : AppColors.softTeal.withValues(alpha: 0.16),
            ),
          ),
          child: Text(
            message.content,
            style: const TextStyle(height: 1.5, color: Color(0xFFEAE9E6)),
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
        decoration: BoxDecoration(
          color: const Color(0xFF242428),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List<Widget>.generate(3, (index) {
            final start = index * 0.18;
            final animation = Tween<double>(begin: 0.55, end: 1).animate(
              CurvedAnimation(
                parent: _controller,
                curve: Interval(start, start + 0.48, curve: Curves.easeInOut),
              ),
            );
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ScaleTransition(
                scale: animation,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.softTeal,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(width: 7, height: 7),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.isThinking,
    required this.validationError,
    required this.padding,
    required this.onChanged,
    required this.onSend,
    required this.onConfigure,
    required this.onRetry,
    required this.canRetry,
    required this.connectionConfigured,
  });

  final TextEditingController controller;
  final bool isThinking;
  final String? validationError;
  final double padding;
  final VoidCallback onChanged;
  final VoidCallback onSend;
  final VoidCallback onConfigure;
  final VoidCallback onRetry;
  final bool canRetry;
  final bool connectionConfigured;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(padding, 12, padding, 14),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.line, width: 0.6)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onConfigure,
                  icon: Icon(
                    connectionConfigured
                        ? Icons.settings_ethernet_rounded
                        : Icons.link_rounded,
                    size: 17,
                  ),
                  label: Text(
                    l10n.text(
                      connectionConfigured
                          ? 'coachManage'
                          : 'coachConnectAction',
                    ),
                  ),
                ),
              ),
              if (validationError != null) ...[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      bottom: 6,
                      start: 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          validationError!,
                          style: const TextStyle(
                            color: AppColors.coral,
                            fontSize: 12,
                          ),
                        ),
                        if (canRetry)
                          TextButton.icon(
                            onPressed: isThinking ? null : onRetry,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: Text(l10n.text('coachRetry')),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              minimumSize: const Size(0, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      enabled: !isThinking,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(2000),
                        FilteringTextInputFormatter.deny(
                          RegExp(
                            r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]',
                          ),
                        ),
                      ],
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 2000,
                      textInputAction: TextInputAction.send,
                      onChanged: (_) => onChanged(),
                      onSubmitted: (_) => onSend(),
                      decoration: InputDecoration(
                        hintText: l10n.text('coachInputHint'),
                        counterText: '',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 17,
                          vertical: 15,
                        ),
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: AppColors.gold),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 54,
                    width: 54,
                    child: IconButton.filled(
                      tooltip: l10n.text('coachSend'),
                      onPressed: isThinking ? null : onSend,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.background,
                        disabledBackgroundColor: AppColors.surfaceRaised,
                        disabledForegroundColor: AppColors.muted,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_upward_rounded),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({
    required this.configured,
    required this.loading,
    required this.onPressed,
  });

  final bool configured;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            configured ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
            color: configured ? AppColors.softTeal : AppColors.gold,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l10n.text(
                configured ? 'coachConnected' : 'coachBackendUnavailable',
              ),
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
          const SizedBox(width: 8),
          if (loading)
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            TextButton(
              onPressed: onPressed,
              child: Text(
                l10n.text(configured ? 'coachManage' : 'coachConnectAction'),
              ),
            ),
        ],
      ),
    );
  }
}
