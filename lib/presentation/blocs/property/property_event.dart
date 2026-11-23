import 'dart:async'; // Add this import

import 'package:equatable/equatable.dart';

abstract class PropertyEvent extends Equatable {
  const PropertyEvent();

  @override
  List<Object?> get props => [];
}

class LoadProperties extends PropertyEvent {
  final bool isRefresh;
  final bool isLoadMore;
  final int limit;
  final String? search;
  final String? type;
  final String? createdById;
  final bool? vacantOnly;

  const LoadProperties({
    this.isRefresh = false,
    this.isLoadMore = false,
    this.limit = 10,
    this.search,
    this.type,
    this.createdById,
    this.vacantOnly,
  });

  @override
  List<Object?> get props =>
      [isRefresh, isLoadMore, limit, search ?? '', type ?? '', createdById ?? '', vacantOnly];
}

class RefreshProperties extends PropertyEvent {
  final Completer<void>? completer;

  const RefreshProperties({this.completer});

  @override
  List<Object?> get props => [completer];
}

class CreateProperty extends PropertyEvent {
  final Map<String, dynamic> propertyData;
  const CreateProperty(this.propertyData);
  @override
  List<Object?> get props => [propertyData];
}

class UpdateProperty extends PropertyEvent {
  final String id;
  final Map<String, dynamic> propertyData;
  const UpdateProperty(this.id, this.propertyData);
  @override
  List<Object?> get props => [id, propertyData];
}

class DeleteProperty extends PropertyEvent {
  final String id;
  const DeleteProperty(this.id);
  @override
  List<Object?> get props => [id];
}
