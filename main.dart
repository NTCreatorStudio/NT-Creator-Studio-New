import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String workerUrl = 'https://nt-creator-studio-api.zibon260.workers.dev/';

void main() => runApp(const NTCreatorApp());

class NTCreatorApp extends StatelessWidget {
  const NTCreatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFFF3030);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NT Creator Studio',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: red,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF101116),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF101116),
          centerTitle: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1B1D25),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      home: const CreatorHome(),
    );
  }
}

class CreatorHome extends StatefulWidget {
  const CreatorHome({super.key});

  @override
  State<CreatorHome> createState() => _CreatorHomeState();
}

class _CreatorHomeState extends State<CreatorHome> {
  final topicController = TextEditingController();
  final extraController = TextEditingController();
  PlatformFile? selectedVideo;
  String language = 'বাংলা + English';
  bool busy = false;

  String titleText = '';
  String descriptionText = '';
  String tagsText = '';
  String thumbnailPrompt = '';
  String statusText = '';

  @override
  void dispose() {
    topicController.dispose();
    extraController.dispose();
    super.dispose();
  }

  Future<void> pickVideo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
      );
      if (result != null && result.files.isNotEmpty) {
        setState(() => selectedVideo = result.files.first);
      }
    } catch (e) {
      showMessage('ভিডিও নির্বাচন করা যায়নি: $e');
    }
  }

  Future<void> generateContent() async {
    final topic = topicController.text.trim();
    if (topic.isEmpty) {
      showMessage('ভিডিওর বিষয় বা কী ঘটেছে তা লিখুন।');
      return;
    }

    setState(() {
      busy = true;
      statusText = 'AI তৈরি করছে...';
    });

    try {
      final response = await http
          .post(
            Uri.parse(workerUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'transcript': topic,
              'extraText': extraController.text.trim(),
              'language': language,
            }),
          )
          .timeout(const Duration(seconds: 90));

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map
            ? (decoded['error'] ?? decoded['message'] ?? response.body)
            : response.body;
        throw Exception(message);
      }
      if (decoded is! Map || decoded['success'] != true) {
        throw Exception('সার্ভার থেকে সঠিক উত্তর পাওয়া যায়নি।');
      }

      dynamic result = decoded['result'];
      Map<String, dynamic> output;
      if (result is String) {
        final cleaned = result
            .replaceAll('```json', '')
            .replaceAll('```', '')
            .trim();
        final start = cleaned.indexOf('{');
        final end = cleaned.lastIndexOf('}');
        if (start >= 0 && end > start) {
          result = cleaned.substring(start, end + 1);
        }
        final parsed = jsonDecode(result);
        if (parsed is! Map) throw Exception('AI-এর উত্তর JSON ফরম্যাটে নেই।');
        output = Map<String, dynamic>.from(parsed);
      } else if (result is Map) {
        output = Map<String, dynamic>.from(result);
      } else {
        throw Exception('AI-এর ফলাফল বোঝা যাচ্ছে না।');
      }

      setState(() {
        titleText = '${output['title'] ?? ''}';
        descriptionText = '${output['description'] ?? ''}';
        final tags = output['tags'];
        tagsText = tags is List ? tags.join(', ') : '${tags ?? ''}';
        thumbnailPrompt = '${output['thumbnail_prompt'] ?? ''}';
        statusText = 'তৈরি হয়েছে — YouTube-এ দেওয়ার আগে যাচাই ও সম্পাদনা করুন।';
      });
    } catch (e) {
      setState(() => statusText = 'সমস্যা হয়েছে');
      showMessage('তৈরি করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
    );
  }

  Widget sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      );

  Widget resultField(String label, String value, {int lines = 3}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: value,
        readOnly: false,
        minLines: lines,
        maxLines: lines + 3,
        decoration: InputDecoration(labelText: label),
        onChanged: (v) {
          setState(() {
            if (label == 'YouTube Title') titleText = v;
            if (label == 'Description') descriptionText = v;
            if (label == 'Tags') tagsText = v;
            if (label == 'Thumbnail Prompt') thumbnailPrompt = v;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NT Creator Studio',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'আপনার ভিডিওর জন্য YouTube কনটেন্ট তৈরি করুন',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'ভিডিও নির্বাচন করুন, বিষয়/ঘটনার বিবরণ লিখুন, তারপর AI দিয়ে Title, Description ও Tags তৈরি করুন।',
              style: TextStyle(color: Colors.white70),
            ),
            sectionTitle('১. ভিডিও নির্বাচন'),
            OutlinedButton.icon(
              onPressed: busy ? null : pickVideo,
              icon: const Icon(Icons.video_library),
              label: Text(selectedVideo == null
                  ? 'মোবাইল থেকে ভিডিও বেছে নিন'
                  : selectedVideo!.name),
            ),
            const SizedBox(height: 6),
            const Text(
              'নোট: এই সংস্করণে ভিডিও ফাইল নির্বাচন করা যায়, কিন্তু ভিডিওর ভেতরের দৃশ্য/অডিও এখনো স্বয়ংক্রিয়ভাবে বিশ্লেষণ হয় না। নিচে ভিডিওর বিষয় বা কথাগুলো লিখুন।',
              style: TextStyle(color: Colors.orangeAccent, fontSize: 12),
            ),
            sectionTitle('২. কনটেন্টের ভাষা'),
            DropdownButtonFormField<String>(
              value: language,
              decoration: const InputDecoration(labelText: 'ভাষা'),
              items: const [
                DropdownMenuItem(
                    value: 'বাংলা + English', child: Text('বাংলা + English')),
                DropdownMenuItem(value: 'বাংলা', child: Text('শুধু বাংলা')),
                DropdownMenuItem(value: 'English', child: Text('English')),
              ],
              onChanged: busy
                  ? null
                  : (v) => setState(() => language = v ?? 'বাংলা + English'),
            ),
            sectionTitle('৩. ভিডিওর বিষয় / কথার বিবরণ'),
            TextField(
              controller: topicController,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText:
                    'উদাহরণ: গ্রামের মিস্ত্রি বাড়ির কাজের বিল বেশি চাইছে, শেষে মজার ঘটনা ঘটে...',
              ),
            ),
            sectionTitle('৪. অতিরিক্ত নির্দেশনা (ঐচ্ছিক)'),
            TextField(
              controller: extraController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText:
                    'যেমন: হাসির টোন রাখবে, NT Media 2.0 চ্যানেলের জন্য SEO-friendly করবে...',
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: busy ? null : generateContent,
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.auto_awesome),
                label: Text(busy ? 'তৈরি হচ্ছে...' : 'AI দিয়ে তৈরি করুন'),
              ),
            ),
            if (statusText.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(statusText, style: const TextStyle(color: Colors.white70)),
            ],
            if (titleText.isNotEmpty ||
                descriptionText.isNotEmpty ||
                tagsText.isNotEmpty ||
                thumbnailPrompt.isNotEmpty) ...[
              sectionTitle('৫. ফলাফল — সম্পাদনা করতে পারবেন'),
              if (titleText.isNotEmpty)
                resultField('YouTube Title', titleText, lines: 2),
              if (descriptionText.isNotEmpty)
                resultField('Description', descriptionText, lines: 4),
              if (tagsText.isNotEmpty) resultField('Tags', tagsText, lines: 2),
              if (thumbnailPrompt.isNotEmpty)
                resultField('Thumbnail Prompt', thumbnailPrompt, lines: 3),
              const Text(
                'এই অ্যাপ এখন ফলাফল তৈরি ও সম্পাদনার জন্য। YouTube-এ আপলোড আপনি নিজে করবেন।',
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
