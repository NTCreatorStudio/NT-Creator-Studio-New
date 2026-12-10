# NT Creator Studio

This ZIP contains the Flutter app source files:
- `lib/main.dart`
- `pubspec.yaml`

## Important
This version sends text entered in the app to the Cloudflare Worker at:
`https://nt-creator-studio-api.zibon260.workers.dev/`

The Worker must accept POST JSON fields:
- `transcript`
- `extraText`
- `language`

It must return JSON like:
{
  "success": true,
  "result": "{\"title\":\"...\",\"description\":\"...\",\"tags\":[\"...\"],\"thumbnail_prompt\":\"...\"}"
}

The app can select a video file, but this version does NOT upload or inspect the video itself. Enter a description/transcript of the video in the text field for AI generation. YouTube publishing is manual.
