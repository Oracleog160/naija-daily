/// AI assistant boundary.
///
/// Deliberately NOT wired to any model yet. When it is, calls must go
/// through a Supabase Edge Function (the model API key must never ship in
/// the app), every answer stays labelled as AI, and price questions are
/// answered only from verified/community price_reports rows — the AI must
/// never invent a price. Usage is logged to ai_usage_logs (owner-only).
class AiService {
  bool get isConnected => false;

  Future<String> ask(String question, {required String notConnectedMessage}) async {
    // Placeholder until the Edge Function exists; honest, not a fake answer.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return notConnectedMessage;
  }
}
