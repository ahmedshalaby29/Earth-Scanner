defmodule WhiteBreadConfig do
  use WhiteBread.SuiteConfiguration

#   suite name:          "All",
#         context:       WhiteBreadContext,
#         feature_paths: ["features/"]

#   suite name:          "Trips",
#         context:       WhiteBreadContext,
#         feature_paths: ["features/create_trip.feature",
#                         "features/view_trip_details.feature",
#                         "features/manage_trip_pictures.feature"]

#   suite name:          "RecommendPrice",
#         context:       WhiteBreadContext,
#         feature_paths: ["features/recommend_price.feature"]

#   suite name:          "EgeSprint2Features",
#         context:       WhiteBreadContext,
#         feature_paths: ["features/admin_trip_filter.feature",
#                         "features/admin_past_trips.feature",
#                         "features/recommend_price.feature"]

#   suite name:          "HighlightedRecommendations",
#         context:       WhiteBreadContext,
#         feature_paths: ["features/highlighted_trip_recommendations.feature"]

#   suite name:          "TripSearch",
#         context:       TripSearchContext,
#         feature_paths: ["features/search_trips.feature"]

#   suite name:          "TripSort",
#         context:       TripSortContext,
#         feature_paths: ["features/sort_trips.feature"]

#   suite name:          "RoleAccess",
#         context:       RoleAccessContext,
#         feature_paths: ["features/role_based_access.feature"]

#   suite name:          "SearchHistory",
#         context:       SearchHistoryContext,
#         feature_paths: ["features/search_history.feature"]

#   suite name:          "PurchaseTicket",
#         context:       PurchaseTicketContext,
#         feature_paths: ["features/purchase_ticket.feature"]

#   suite name:          "ReturnTicket",
#         context:       ReturnTicketContext,
#         feature_paths: ["features/return_ticket.feature"]

#   suite name:          "TripStatusLabels",
#         context:       TripStatusLabelsContext,
#         feature_paths: ["features/trip_status_labels.feature"]

#   suite name:          "RestrictPastTrips",
#         context:       RestrictPastTripsContext,
#         feature_paths: ["features/restrict_past_trips.feature"]

#   suite name:          "SimilarTripRecommendations",
#         context:       SimilarTripRecommendationsContext,
#         feature_paths: ["features/similar_trip_recommendations.feature"]

  suite name:          "MyTrips",
        context:       MyTripsContext,
        feature_paths: ["features/my_trips.feature"]

  suite name:          "AdminMyTrips",
        context:       AdminMyTripsContext,
        feature_paths: ["features/admin_my_trips.feature"]

  suite name:          "AdminTripAccessIsolation",
        context:       AdminTripAccessIsolationContext,
        feature_paths: ["features/admin_trip_access_isolation.feature"]

  suite name:          "UnauthorizedAccessRestriction",
        context:       UnauthorizedAccessRestrictionContext,
        feature_paths: ["features/unauthorized_access_restriction.feature"]

  suite name:          "SubmitReviews",
        context:       SubmitReviewsContext,
        feature_paths: ["features/submit_reviews.feature"]

  suite name:          "EditDeleteReviews",
        context:       SubmitReviewsContext,
        feature_paths: ["features/edit_delete_reviews.feature"]

  suite name:          "LoyaltyPoints",
        context:       LoyaltyPointsContext,
        feature_paths: ["features/loyalty_points.feature"]

  suite name:          "AverageRatings",
        context:       WhiteBreadContext,
        feature_paths: ["features/average_rating_display.feature"]

  suite name:          "ViewPointsBalance",
        context:       ViewPointsBalanceContext,
        feature_paths: ["features/view_points_balance.feature"]
end
