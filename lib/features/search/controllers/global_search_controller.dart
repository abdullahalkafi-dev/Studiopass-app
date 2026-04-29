import 'package:get/get.dart';
import '../../../core/models/broadcast_model.dart';
import '../../home/controllers/home_controller.dart';

class GlobalSearchController extends GetxController {
  final HomeController homeController = Get.find<HomeController>();

  var searchQuery = ''.obs;
  var selectedCategory = 'All'.obs;
  
  // Combined list of all broadcasts
  List<BroadcastModel> get allBroadcasts => [
    ...homeController.radioList,
    ...homeController.tvList,
    ...homeController.channelsList,
  ];

  // Filtered results based on query and category
  List<BroadcastModel> get filteredResults {
    String query = searchQuery.value.toLowerCase();
    
    return allBroadcasts.where((item) {
      bool matchesQuery = item.name.toLowerCase().contains(query) || 
                          item.description.toLowerCase().contains(query);
      
      bool matchesCategory = selectedCategory.value == 'All' || 
                             (selectedCategory.value == 'Radios' && item.type == 'radio') ||
                             (selectedCategory.value == 'TVs' && item.type == 'tv') ||
                             (selectedCategory.value == 'Channels' && item.type == 'channel');
      
      return matchesQuery && matchesCategory;
    }).toList();
  }

  void updateQuery(String query) {
    searchQuery.value = query;
  }

  void updateCategory(String category) {
    selectedCategory.value = category;
  }
}
