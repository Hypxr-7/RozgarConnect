// Mock CNIC verification system
// In production, this would be replaced with a real verification API

class CNICValidator {
  // List of valid CNICs for testing
  static final Set<String> _validCNICs = {
    '42101-1234567-1',
    '42201-2345678-2',
    '42301-3456789-3',
    '61101-4567890-4',
    '61201-5678901-5',
    '33101-6789012-6',
    '33201-7890123-7',
    '37301-8901234-8',
    '54401-9012345-9',
    '17101-0123456-0',
  };

  static bool isValid(String cnic) {
    // Remove any spaces or dashes for comparison
    String cleanCNIC = cnic.replaceAll(RegExp(r'[\s-]'), '');
    String formattedCNIC = _formatCNIC(cleanCNIC);
    
    return _validCNICs.contains(formattedCNIC);
  }

  static String _formatCNIC(String cnic) {
    // Format: XXXXX-XXXXXXX-X
    if (cnic.length != 13) return cnic;
    
    return '${cnic.substring(0, 5)}-${cnic.substring(5, 12)}-${cnic.substring(12)}';
  }

  static String formatCNICInput(String input) {
    // Remove any non-digit characters
    String digits = input.replaceAll(RegExp(r'[^\d]'), '');
    
    // Limit to 13 digits
    if (digits.length > 13) {
      digits = digits.substring(0, 13);
    }
    
    // Format with dashes
    if (digits.length <= 5) {
      return digits;
    } else if (digits.length <= 12) {
      return '${digits.substring(0, 5)}-${digits.substring(5)}';
    } else {
      return '${digits.substring(0, 5)}-${digits.substring(5, 12)}-${digits.substring(12)}';
    }
  }

  static List<String> getValidCNICs() {
    return _validCNICs.toList();
  }
}
