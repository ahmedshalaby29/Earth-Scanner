Feature: Unauthorized Access Restriction (FR-25)
  As a system
  I want to prevent unauthorized users from accessing any protected data or pages
  So that sensitive information remains secure

  Background:
    Given the application is running

  # Acceptance Criteria: Protected routes require login
  Scenario: Guest tries /trips → redirected to login
    Given I am not logged in
    When I try to navigate to "/trips"
    Then I should be redirected to "/login"
    And I should see an error message "You must be logged in to access this page"

  Scenario: Guest tries /trips/new → redirected to login
    Given I am not logged in
    When I try to navigate to "/trips/new"
    Then I should be redirected to "/login"
    And I should see an error message "You must be logged in to access this page"

  Scenario: Guest tries /trips/past → redirected to login
    Given I am not logged in
    When I try to navigate to "/trips/past"
    Then I should be redirected to "/login"
    And I should see an error message "You must be logged in to access this page"

  Scenario: Guest tries /trips/my-trips → redirected to login
    Given I am not logged in
    When I try to navigate to "/trips/my-trips"
    Then I should be redirected to "/login"
    And I should see an error message "You must be logged in to access this page"

  Scenario: Guest tries /trips/:id → redirected to login
    Given I am not logged in
    And a trip exists with id "123"
    When I try to navigate to "/trips/123"
    Then I should be redirected to "/login"
    And I should see an error message "You must be logged in to access this page"

  Scenario: Guest tries /trips/:id/edit → redirected to login
    Given I am not logged in
    And a trip exists with id "123"
    When I try to navigate to "/trips/123/edit"
    Then I should be redirected to "/login"
    And I should see an error message "You must be logged in to access this page"

  Scenario: Guest tries /profile/edit → redirected to login
    Given I am not logged in
    When I try to navigate to "/profile/edit"
    Then I should be redirected to "/login"
    And I should see an error message "You must be logged in to access this page"

  Scenario: Guest tries /profile/delete → redirected to login
    Given I am not logged in
    When I try to navigate to "/profile/delete"
    Then I should be redirected to "/login"
    And I should see an error message "You must be logged in to access this page"

  Scenario: Authenticated user can access protected routes
    Given I am logged in as a regular user
    When I navigate to "/trips"
    Then I should not be redirected to login
    And the current URL should contain "/trips"

