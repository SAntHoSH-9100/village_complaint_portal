import '../models/ai_complaint_result.dart';

class AIComplaintService {
  static AIComplaintResult analyzeComplaint(String complaint) {
    final text = complaint.toLowerCase();

    // WATER
    if (_containsAny(text, [
      'water',
      'drinking water',
      'water supply',
      'tap',
      'నీరు',
      'నీటి',
      'నీటి సరఫరా',
    ])) {
      return AIComplaintResult(
        department: 'Water Supply',
        priority: 'High',
        confidence: 95,
        reason: 'The complaint appears to be related to water supply.',
      );
    }

    // ELECTRICITY
    if (_containsAny(text, [
      'electricity',
      'current',
      'power',
      'electric',
      'street light',
      'streetlight',
      'విద్యుత్',
      'కరెంట్',
    ])) {
      return AIComplaintResult(
        department: 'Electricity',
        priority: 'High',
        confidence: 94,
        reason: 'The complaint appears to be related to electricity.',
      );
    }

    // ROADS
    if (_containsAny(text, [
      'road',
      'pothole',
      'potholes',
      'street',
      'bridge',
      'రోడ్డు',
      'రహదారి',
      'గుంత',
    ])) {
      return AIComplaintResult(
        department: 'Roads & Transportation',
        priority: 'Medium',
        confidence: 92,
        reason: 'The complaint appears to be related to roads.',
      );
    }

    // SANITATION
    if (_containsAny(text, [
      'garbage',
      'waste',
      'trash',
      'sanitation',
      'cleaning',
      'చెత్త',
      'వ్యర్థాలు',
    ])) {
      return AIComplaintResult(
        department: 'Sanitation',
        priority: 'Medium',
        confidence: 93,
        reason: 'The complaint appears to be related to sanitation.',
      );
    }

    // DRAINAGE
    if (_containsAny(text, [
      'drain',
      'drainage',
      'sewage',
      'sewer',
      'overflow',
      'కాలువ',
      'మురుగు',
    ])) {
      return AIComplaintResult(
        department: 'Drainage',
        priority: 'High',
        confidence: 91,
        reason: 'The complaint appears to be related to drainage.',
      );
    }

    // HEALTH
    if (_containsAny(text, [
      'hospital',
      'doctor',
      'medicine',
      'health',
      'healthcare',
      'clinic',
      'ఆసుపత్రి',
      'మందులు',
      'వైద్యం',
    ])) {
      return AIComplaintResult(
        department: 'Health',
        priority: 'High',
        confidence: 94,
        reason: 'The complaint appears to be related to healthcare.',
      );
    }

    // EDUCATION
    if (_containsAny(text, [
      'school',
      'teacher',
      'education',
      'student',
      'classroom',
      'పాఠశాల',
      'ఉపాధ్యాయుడు',
    ])) {
      return AIComplaintResult(
        department: 'Education',
        priority: 'Medium',
        confidence: 90,
        reason: 'The complaint appears to be related to education.',
      );
    }

    // AGRICULTURE
    if (_containsAny(text, [
      'crop',
      'farmer',
      'agriculture',
      'irrigation',
      'fertilizer',
      'farming',
      'పంట',
      'రైతు',
      'వ్యవసాయం',
      'సాగునీరు',
    ])) {
      return AIComplaintResult(
        department: 'Agriculture',
        priority: 'Medium',
        confidence: 89,
        reason: 'The complaint appears to be related to agriculture.',
      );
    }

    // GENERAL
    return AIComplaintResult(
      department: 'General Administration',
      priority: 'Medium',
      confidence: 70,
      reason: 'The complaint could not be clearly classified.',
    );
  }

  static bool _containsAny(String text, List<String> keywords) {
    for (final keyword in keywords) {
      if (text.contains(keyword.toLowerCase())) {
        return true;
      }
    }

    return false;
  }
}
