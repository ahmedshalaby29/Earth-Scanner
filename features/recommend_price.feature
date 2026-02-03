Feature: Recommend Price Calculation (FR-10)
  As an admin
  I want to see a recommended price based on similar trips
  So that I can price new trips competitively

  Scenario: AC-FR10-BDD-01 - Recommend button appears on new trip form
    Given I am logged in as "admin@test.com" with password "password123"
    When I navigate to "/trips/new"
    Then I should see the text "Recommend"
    And I should see an element with ID "recommend-price-btn"

  Scenario: AC-FR10-BDD-02 - Clicking recommend with similar trips shows price
    Given I am logged in as "admin@test.com" with password "password123"
    And a trip exists with transportation "plane", duration 5 days, and price "100.00"
    And a trip exists with transportation "plane", duration 5 days, and price "200.00"
    When I navigate to "/trips/new"
    And I fill in "source_city" with "Paris"
    And I fill in "destination_city" with "London"
    And I select "plane" for "transportation_mean"
    And I fill in "departure_date" with a date 30 days from now
    And I fill in "arrival_date" with a date 35 days from now
    And I fill in "co2_degree" with "50.5"
    And I fill in "available_tickets" with "10"
    And I click the element with ID "recommend-price-btn"
    Then I should see the text "Recommended Price"
    And I should see the text "€150.00"
    And I should see an element with ID "recommended-price-display"

  Scenario: AC-FR10-BDD-03 - Clicking recommend without similar trips shows warning
    Given I am logged in as "admin@test.com" with password "password123"
    When I navigate to "/trips/new"
    And I fill in "source_city" with "Paris"
    And I fill in "destination_city" with "London"
    And I select "bus" for "transportation_mean"
    And I fill in "departure_date" with a date 30 days from now
    And I fill in "arrival_date" with a date 35 days from now
    And I fill in "co2_degree" with "30.0"
    And I fill in "available_tickets" with "10"
    And I click the element with ID "recommend-price-btn"
    Then I should see the text "No similar trips found"
    And I should see an element with ID "no-similar-trips"

  Scenario: AC-FR10-BDD-04 - Admin can ignore recommendation and enter own price
    Given I am logged in as "admin@test.com" with password "password123"
    And a trip exists with transportation "train", duration 3 days, and price "75.00"
    When I navigate to "/trips/new"
    And I fill in "source_city" with "Madrid"
    And I fill in "destination_city" with "Barcelona"
    And I select "train" for "transportation_mean"
    And I fill in "departure_date" with a date 30 days from now
    And I fill in "arrival_date" with a date 33 days from now
    And I fill in "co2_degree" with "20.0"
    And I fill in "available_tickets" with "15"
    And I click the element with ID "recommend-price-btn"
    And I should see the text "€75.00"
    When I fill in "price" with "99.99"
    Then the "price" field should contain "99.99"

  Scenario: AC-FR10-BDD-05 - Recommendation includes trips within ±1 day duration
    Given I am logged in as "admin@test.com" with password "password123"
    And a trip exists with transportation "bus", duration 4 days, and price "40.00"
    And a trip exists with transportation "bus", duration 5 days, and price "50.00"
    And a trip exists with transportation "bus", duration 6 days, and price "60.00"
    When I navigate to "/trips/new"
    And I fill in "source_city" with "Berlin"
    And I fill in "destination_city" with "Munich"
    And I select "bus" for "transportation_mean"
    And I fill in "departure_date" with a date 30 days from now
    And I fill in "arrival_date" with a date 35 days from now
    And I fill in "co2_degree" with "25.0"
    And I fill in "available_tickets" with "20"
    And I click the element with ID "recommend-price-btn"
    Then I should see the text "€50.00"

  Scenario: AC-FR10-BDD-06 - Recommendation excludes different transportation
    Given I am logged in as "admin@test.com" with password "password123"
    And a trip exists with transportation "plane", duration 3 days, and price "200.00"
    And a trip exists with transportation "bus", duration 3 days, and price "50.00"
    When I navigate to "/trips/new"
    And I fill in "source_city" with "Tokyo"
    And I fill in "destination_city" with "Osaka"
    And I select "plane" for "transportation_mean"
    And I fill in "departure_date" with a date 30 days from now
    And I fill in "arrival_date" with a date 33 days from now
    And I fill in "co2_degree" with "100.0"
    And I fill in "available_tickets" with "50"
    And I click the element with ID "recommend-price-btn"
    Then I should see the text "€200.00"
    And I should not see the text "€50.00"
