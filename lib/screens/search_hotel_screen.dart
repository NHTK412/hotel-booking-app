import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/core/utils/media_url_resolver.dart';
import 'package:hotel_booking_app/data/model/accommodation/accommodation_summary.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/repositories/accommodation_repository.dart';
import 'package:hotel_booking_app/data/service/accommodation_service.dart';

class SearchHotelScreen extends StatefulWidget {
  const SearchHotelScreen({super.key});

  @override
  State<SearchHotelScreen> createState() => _SearchHotelScreenState();
}

class _SearchHotelScreenState extends State<SearchHotelScreen> {
  static const List<String> _popularSuggestions = [
    'Đà Nẵng',
    'Hồ Chí Minh',
    'Hà Nội',
    'Đà Lạt',
    'Phú Quốc',
    'Nha Trang',
  ];

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AccommodationRepository _accommodationRepository =
      AccommodationRepository(AccommodationService());

  List<AccommodationSummary> _searchResults = [];
  bool _isLoading = false;
  bool _isError = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = -1;
  static const int _pageSize = 10;
  String _currentKeyword = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _translateType(String? rawType) {
    switch (rawType?.toUpperCase()) {
      case 'HOTEL':
        return 'Khách sạn';
      case 'HOMESTAY':
        return 'Homestay';
      case 'APARTMENT':
        return 'Căn hộ';
      case 'HOSTEL':
        return 'Nhà nghỉ';
      case 'RESORT':
        return 'Khu nghỉ dưỡng';
      default:
        return 'Chỗ nghỉ';
    }
  }

  void _startSearch(String keyword) {
    final String trimmed = keyword.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _currentKeyword = '';
        _searchResults = [];
        _isError = false;
        _hasMore = true;
        _currentPage = -1;
      });
      return;
    }

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }

    setState(() {
      _currentKeyword = trimmed;
      _searchResults = [];
      _isError = false;
      _hasMore = true;
      _currentPage = -1;
    });

    _fetchSearchResults();
  }

  Future<void> _fetchSearchResults({bool loadMore = false}) async {
    if (_currentKeyword.isEmpty) return;
    if (!loadMore && _isLoading) return;
    if (loadMore && (_isLoadingMore || !_hasMore)) return;

    final int targetPage = loadMore ? _currentPage + 1 : 0;

    setState(() {
      if (loadMore) {
        _isLoadingMore = true;
      } else {
        _isLoading = true;
        _isError = false;
        _hasMore = true;
      }
    });

    List<AccommodationSummary> fetchedResults = [];
    String? error;

    try {
      final ApiResponse<List<AccommodationSummary>> response =
          await _accommodationRepository.getAllAccommodationsBySearch(
            _currentKeyword,
            targetPage,
            _pageSize,
          );

      if (response.success == true) {
        fetchedResults = response.data ?? [];
      } else {
        error = response.message ?? 'Không thể tải danh sách khách sạn.';
      }
    } catch (e) {
      error = e.toString();
    }

    if (!mounted) return;

    setState(() {
      if (loadMore) {
        _isLoadingMore = false;
        if (error == null) {
          _searchResults.addAll(fetchedResults);
          _currentPage = targetPage;
          _hasMore = fetchedResults.length >= _pageSize;
        } else {
          _hasMore = false;
        }
      } else {
        _isLoading = false;
        if (error == null) {
          _searchResults = fetchedResults;
          _currentPage = targetPage;
          _hasMore = fetchedResults.length >= _pageSize;
          _isError = false;
        } else {
          _searchResults = [];
          _isError = true;
        }
      }
    });

    if (loadMore && error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _searchResults.isEmpty) return;
    const double threshold = 200;
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - threshold &&
        !_isLoading &&
        !_isLoadingMore &&
        _hasMore) {
      _fetchSearchResults(loadMore: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: _buildSearchBar(),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_isError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              const Text(
                'Đã có lỗi xảy ra. Vui lòng thử lại.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => _fetchSearchResults(),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (_currentKeyword.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gợi ý tìm kiếm phổ biến',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _popularSuggestions.map((item) {
                return ActionChip(
                  avatar: const Icon(
                    Icons.trending_up_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  label: Text(item),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  onPressed: () {
                    _searchController.text = item;
                    _startSearch(item);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 54,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                'Không tìm thấy chỗ nghỉ phù hợp với "$_currentKeyword"',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      controller: _scrollController,
      itemCount: _searchResults.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= _searchResults.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildResultCard(accommodation: _searchResults[index]),
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            onSubmitted: _startSearch,
            decoration: InputDecoration(
              hintText: 'Tìm tên khách sạn, khu vực...',
              fillColor: AppColors.surface,
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.primary,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        _startSearch('');
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: () => context.pop(),
          child: const Text(
            'Hủy',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultCard({required AccommodationSummary accommodation}) {
    final double rating = accommodation.averageRating ?? 0.0;

    return GestureDetector(
      onTap: () =>
          context.push('/accommodation/${accommodation.accommodationId}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                  child: Image.network(
                    MediaUrlResolver.resolve(accommodation.image),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: 176,
                    errorBuilder: (_, __, ___) => Container(
                      height: 176,
                      color: AppColors.surfaceMuted,
                      child: const Center(
                        child: Icon(
                          Icons.hotel_outlined,
                          size: 44,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.hotel_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _translateType(accommodation.type),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (accommodation.hasDiscount)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        accommodation.getDiscountLabel(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          accommodation.accommodationName ?? 'Chưa có tên',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (rating > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.starSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.starBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 14,
                                color: AppColors.star,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: AppColors.starText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          accommodation.address ?? 'Chưa cập nhật địa chỉ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Giá mỗi đêm',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (accommodation.hasDiscount)
                            Text(
                              '${accommodation.getOriginalPriceToString()} đ',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          Text(
                            '${accommodation.getFinalPriceToString()} đ',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
