import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/repositories/property_repository.dart';
import 'property_event.dart';
import 'property_state.dart';

export 'property_event.dart';
export 'property_state.dart';

class PropertyBloc extends Bloc<PropertyEvent, PropertyState> {
  final PropertyRepository _propertyRepository;

  PropertyBloc(this._propertyRepository) : super(const PropertyInitial()) {
    on<LoadProperties>(_onLoadProperties);
    on<RefreshProperties>(_onRefreshProperties);
    on<CreateProperty>(_onCreateProperty);
    on<UpdateProperty>(_onUpdateProperty);
    on<DeleteProperty>(_onDeleteProperty);
  }

  Future<void> _onRefreshProperties(
      RefreshProperties event, Emitter<PropertyState> emit) async {
    final currentState = state;
    try {
      final response = await _propertyRepository.getProperties(
        page: 1, // Reset to first page on refresh
        limit: 10, // Default limit
      );
      emit(PropertyLoaded(
        response.data,
        currentPage: response.currentPage,
        hasReachedMax: response.currentPage >= response.totalPages,
        isLoadingMore: false,
        vacantOnly:
            (currentState is PropertyLoaded ? currentState.vacantOnly : false),
      ));
      event.completer?.complete();
    } catch (e) {
      if (state is PropertyLoaded) {
        emit((state as PropertyLoaded).copyWith(
          operationError: e.toString(),
          operationTimestamp: DateTime.now().millisecondsSinceEpoch,
        ));
      } else {
        emit(PropertyError(e.toString()));
      }
      event.completer?.complete();
    }
  }

  Future<void> _onLoadProperties(
      LoadProperties event, Emitter<PropertyState> emit) async {
    final currentState = state;

    if (event.isRefresh) {
      // Don't emit loading if we are just refreshing and already have data loaded
    } else if (currentState is! PropertyLoaded) {
      emit(const PropertyLoading());
    } else if (event.isLoadMore) {
      if (currentState.hasReachedMax || currentState.isLoadingMore) return;
      emit(currentState.copyWith(isLoadingMore: true));
    }

    try {
      final int pageToLoad = event.isRefresh
          ? 1
          : (currentState is PropertyLoaded && event.isLoadMore)
              ? currentState.currentPage + 1
              : 1;

      final response = await _propertyRepository.getProperties(
        page: pageToLoad,
        limit: event.limit,
        search: event.search,
        type: event.type,
        createdById: event.createdById,
        vacantOnly: event.vacantOnly,
      );

      if (event.isLoadMore && currentState is PropertyLoaded) {
        emit(currentState.copyWith(
          properties: [...currentState.properties, ...response.data],
          currentPage: response.currentPage,
          hasReachedMax: response.currentPage >= response.totalPages,
          isLoadingMore: false,
        ));
      } else {
        emit(PropertyLoaded(
          response.data,
          currentPage: response.currentPage,
          hasReachedMax: response.currentPage >= response.totalPages,
          vacantOnly: event.vacantOnly ?? false,
        ));
      }
    } catch (e) {
      if (state is PropertyLoaded) {
        emit((state as PropertyLoaded).copyWith(
          isLoadingMore: false,
          operationError: e.toString(),
          operationTimestamp: DateTime.now().millisecondsSinceEpoch,
        ));
      } else {
        emit(PropertyError(e.toString()));
      }
    }
  }

  Future<void> _onCreateProperty(
      CreateProperty event, Emitter<PropertyState> emit) async {
    final currentState = state;
    if (currentState is PropertyLoaded) {
      emit(currentState.copyWith(isOperationLoading: true));
    } else {
      emit(const PropertyLoading());
    }

    try {
      await _propertyRepository.createProperty(event.propertyData);
      if (state is PropertyLoaded) {
        emit((state as PropertyLoaded).copyWith(
          isOperationLoading: false,
          operationSuccess: 'Property created successfully',
          operationTimestamp: DateTime.now().millisecondsSinceEpoch,
        ));
      } else {
        emit(const PropertyOperationSuccess('Property created successfully'));
      }
      add(const LoadProperties()); // Reload list
    } catch (e) {
      if (state is PropertyLoaded) {
        emit((state as PropertyLoaded).copyWith(
          isOperationLoading: false,
          operationError: e.toString(),
          operationTimestamp: DateTime.now().millisecondsSinceEpoch,
        ));
      } else {
        emit(PropertyError(e.toString()));
      }
    }
  }

  Future<void> _onUpdateProperty(
      UpdateProperty event, Emitter<PropertyState> emit) async {
    final currentState = state;
    if (currentState is PropertyLoaded) {
      emit(currentState.copyWith(isOperationLoading: true));
    } else {
      emit(const PropertyLoading());
    }

    try {
      await _propertyRepository.updateProperty(event.id, event.propertyData);
      if (state is PropertyLoaded) {
        emit((state as PropertyLoaded).copyWith(
          isOperationLoading: false,
          operationSuccess: 'Property updated successfully',
          operationTimestamp: DateTime.now().millisecondsSinceEpoch,
        ));
      } else {
        emit(const PropertyOperationSuccess('Property updated successfully'));
      }
      add(const LoadProperties()); // Reload list
    } catch (e) {
      if (state is PropertyLoaded) {
        emit((state as PropertyLoaded).copyWith(
          isOperationLoading: false,
          operationError: e.toString(),
          operationTimestamp: DateTime.now().millisecondsSinceEpoch,
        ));
      } else {
        emit(PropertyError(e.toString()));
      }
    }
  }

  Future<void> _onDeleteProperty(
      DeleteProperty event, Emitter<PropertyState> emit) async {
    final currentState = state;
    if (currentState is PropertyLoaded) {
      emit(currentState.copyWith(isOperationLoading: true));
    } else {
      emit(const PropertyLoading());
    }

    try {
      await _propertyRepository.deleteProperty(event.id);
      if (state is PropertyLoaded) {
        emit((state as PropertyLoaded).copyWith(
          isOperationLoading: false,
          operationSuccess: 'Property deleted successfully',
          operationTimestamp: DateTime.now().millisecondsSinceEpoch,
        ));
      } else {
        emit(const PropertyOperationSuccess('Property deleted successfully'));
      }
      add(const LoadProperties()); // Reload list
    } catch (e) {
      if (state is PropertyLoaded) {
        emit((state as PropertyLoaded).copyWith(
          isOperationLoading: false,
          operationError: e.toString(),
          operationTimestamp: DateTime.now().millisecondsSinceEpoch,
        ));
      } else {
        emit(PropertyError(e.toString()));
      }
    }
  }
}
