/// Every path in the app, matching the screen numbers in the design.
abstract final class Routes {
  static const login = '/login'; // 01
  static const groups = '/groups'; // 02
  static const home = '/home'; // 03
  static const meetings = '/meetings'; // 04
  static String meeting(String id) => '/meetings/$id'; // 05
  static String review(String id) => '/meetings/$id/review'; // 06

  /// Full screen form; [planId] preselects a suggested book.
  static const newMeetingPath = '/new-meeting';
  static String newMeeting({String? planId}) => Uri(
        path: newMeetingPath,
        queryParameters: planId == null ? null : {'plan': planId},
      ).toString();

  static const plan = '/plan'; // 07
  static const suggestBook = '/plan/suggest'; // 08
  static const profile = '/profile'; // 09
  static const addBook = '/profile/add-book'; // 10
  static const styleGuide = '/style-guide';
}
