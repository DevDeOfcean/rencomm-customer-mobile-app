import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/constants/app_constants.dart';

part 'add_property_state.dart';

class AddPropertyCubit extends Cubit<AddPropertyState> {
  AddPropertyCubit() : super(const AddPropertyState());

  void updateBasicInfo({String? name, String? address}) {
    emit(state.copyWith(
      name: name,
      address: address,
      errorMessage: null, // Clear error on change
    ));
  }

  void updateType(String type) {
    emit(state.copyWith(
      selectedType: type,
      errorMessage: null,
    ));
  }

  void updateFloorsCount(int count) {
    emit(state.copyWith(numFloors: count));
  }

  void updateUnitsPerFloorCount(int count) {
    emit(state.copyWith(unitsPerFloor: count));
  }

  void generateInitialStructure() {
    if (state.buildingFloors.isEmpty) {
      final floors = List.generate(state.numFloors, (floorIndex) {
        final floorRooms = List.generate(
            state.unitsPerFloor,
            (roomIndex) => <String, dynamic>{
                  'number': '${floorIndex + 1}0${roomIndex + 1}',
                });
        return <String, dynamic>{
          'number': 'Floor ${floorIndex + 1}',
          'rooms': floorRooms,
        };
      });
      emit(state.copyWith(buildingFloors: floors));
    }
  }

  // Flat Management
  void addFloor() {
    final newFloors = List<Map<String, dynamic>>.from(state.buildingFloors);
    newFloors.add({
      'number': 'Floor ${newFloors.length + 1}',
      'rooms': <Map<String, dynamic>>[],
    });
    emit(state.copyWith(buildingFloors: newFloors));
  }

  void removeFloor(int index) {
    final newFloors = List<Map<String, dynamic>>.from(state.buildingFloors);
    newFloors.removeAt(index);
    emit(state.copyWith(buildingFloors: newFloors));
  }

  void updateFloorName(int index, String value) {
    final newFloors = List<Map<String, dynamic>>.from(state.buildingFloors);
    newFloors[index] = {...newFloors[index], 'number': value};
    emit(state.copyWith(buildingFloors: newFloors));
  }

  // Flat Unit Management
  void addUnitToFloor(int floorIndex) {
    final newFloors = List<Map<String, dynamic>>.from(state.buildingFloors);
    final rooms =
        List<Map<String, dynamic>>.from(newFloors[floorIndex]['rooms']);
    rooms.add({'number': ''});
    newFloors[floorIndex] = {...newFloors[floorIndex], 'rooms': rooms};
    emit(state.copyWith(buildingFloors: newFloors));
  }

  void removeUnitFromFloor(int floorIndex, int roomIndex) {
    final newFloors = List<Map<String, dynamic>>.from(state.buildingFloors);
    final rooms =
        List<Map<String, dynamic>>.from(newFloors[floorIndex]['rooms']);
    rooms.removeAt(roomIndex);
    newFloors[floorIndex] = {...newFloors[floorIndex], 'rooms': rooms};
    emit(state.copyWith(buildingFloors: newFloors));
  }

  void updateUnitName(int floorIndex, int roomIndex, String value) {
    final newFloors = List<Map<String, dynamic>>.from(state.buildingFloors);
    final rooms =
        List<Map<String, dynamic>>.from(newFloors[floorIndex]['rooms']);
    rooms[roomIndex] = {'number': value};
    newFloors[floorIndex] = {...newFloors[floorIndex], 'rooms': rooms};
    emit(state.copyWith(buildingFloors: newFloors));
  }

  // Navigation & Validation
  bool validateStep1() {
    if (state.name.isEmpty) {
      emit(state.copyWith(errorMessage: 'Property Name is required'));
      return false;
    }
    if (state.address.isEmpty) {
      emit(state.copyWith(errorMessage: 'Address is required'));
      return false;
    }

    if (state.numFloors <= 0 || state.unitsPerFloor <= 0) {
      emit(state.copyWith(errorMessage: 'Floors and units must be > 0'));
      return false;
    }

    emit(state.copyWith(errorMessage: null));
    return true;
  }

  void nextStep() {
    if (validateStep1()) {
      generateInitialStructure();
      emit(state.copyWith(currentStep: 2));
    }
  }

  void prevStep() {
    emit(state.copyWith(currentStep: 1));
  }

  Map<String, dynamic>? validateAndGetSubmissionData() {
    // Validate final structure
    for (var floor in state.buildingFloors) {
      final rooms = floor['rooms'] as List<dynamic>;
      if (rooms.isEmpty) {
        emit(state.copyWith(
            errorMessage: 'Each floor must have at least one unit'));
        return null;
      }
      for (var room in rooms) {
        if ((room['number'] as String).trim().isEmpty) {
          emit(state.copyWith(errorMessage: 'All unit names must be filled'));
          return null;
        }
      }
    }

    final Map<String, dynamic> propertyData = {
      'name': state.name,
      'type': state.selectedType,
      'address': state.address,
      'floors': state.buildingFloors,
    };

    return propertyData;
  }
}
