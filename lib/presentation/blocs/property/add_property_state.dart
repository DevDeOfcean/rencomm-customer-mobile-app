part of 'add_property_cubit.dart';

class AddPropertyState extends Equatable {
  final int currentStep;
  final String name;
  final String address;
  final String selectedType;
  final int numFloors;
  final int unitsPerFloor;
  final List<Map<String, dynamic>> buildingFloors;
  final String? errorMessage;

  const AddPropertyState({
    this.currentStep = 1,
    this.name = '',
    this.address = '',
    this.selectedType = AppConstants.propertyTypeFlat,
    this.numFloors = 1,
    this.unitsPerFloor = 1,
    this.buildingFloors = const [],
    this.errorMessage,
  });

  AddPropertyState copyWith({
    int? currentStep,
    String? name,
    String? address,
    String? selectedType,
    int? numFloors,
    int? unitsPerFloor,
    List<Map<String, dynamic>>? buildingFloors,
    String? errorMessage,
  }) {
    return AddPropertyState(
      currentStep: currentStep ?? this.currentStep,
      name: name ?? this.name,
      address: address ?? this.address,
      selectedType: selectedType ?? this.selectedType,
      numFloors: numFloors ?? this.numFloors,
      unitsPerFloor: unitsPerFloor ?? this.unitsPerFloor,
      // Note: For deep state updates we rely on fresh lists being passed in copyWith
      buildingFloors: buildingFloors ?? this.buildingFloors,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        currentStep,
        name,
        address,
        selectedType,
        numFloors,
        unitsPerFloor,
        buildingFloors,
        errorMessage,
      ];
}
