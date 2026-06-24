import 'package:get/get.dart';
import '../../../core/models/station_model.dart';
import '../../home/controllers/home_controller.dart';

class GlobalSearchController extends GetxController {
  final HomeController homeController = Get.find<HomeController>();

  var searchQuery = ''.obs;
  var selectedCategory = 'All'.obs;
  
  // Combined list of all stations
  List<StationModel> get allStations => [
    ...homeController.radioList,
    ...homeController.tvList,
    ...homeController.channelsList,
  ];

  // Filtered results based on query and category
  List<StationModel> get filteredResults {
    String query = searchQuery.value.toLowerCase();
    
    return allStations.where((item) {
      bool matchesQuery = item.name.toLowerCase().contains(query) || 
                          item.stationCode.toLowerCase().contains(query);
      
      bool matchesCategory = selectedCategory.value == 'All' || 
                             (selectedCategory.value == 'Radios' && item.category == 'radio') ||
                             (selectedCategory.value == 'TVs' && item.category == 'tv') ||
                             (selectedCategory.value == 'Channels' && item.category == 'channel');
      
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
