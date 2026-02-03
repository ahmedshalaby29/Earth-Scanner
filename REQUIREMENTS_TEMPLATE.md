# EarthScanner - Requirements Document

## Document Information
- **Project**: EarthScanner
- **Version**: 1.0
- **Date**: 31.10.2025
- **Team**: Team 13

## Table of Contents
1. [Functional Requirements](#functional-requirements)
2. [Non-Functional Requirements](#non-functional-requirements)
3. [Epic Overview](#epic-overview)

---

## Epic Overview

| Epic ID | Epic Name | Description | Priority | # of Stories |
|---------|-----------|-------------|----------|--------------|
| EP-01 | User Management | User registration, authentication, and profile management | High | 5 |
| EP-02 | Trip Management (Admin) | Admin functionality for creating and managing trips | High | 6 |
| EP-03 | Trip Search & Booking | User functionality for searching and booking trips | High | 9 |
| EP-04 | Recommendations | Trip recommendations and search history | Medium | 2 |
| EP-05 | [Your Feature 1] | [Description] | Medium/High | TBD |
| EP-06 | [Your Feature 2] | [Description] | Medium/High | TBD |

---

## Functional Requirements

### Epic 1: User Management (EP-01)

#### FR-01: User Self-Registration
**As a** visitor
**I want to** register for an account
**So that** I can access the platform features

**Priority**: High
**Dependencies**: None

**Acceptance Criteria**:
- AC-01.1: System displays registration form with fields: username, password, confirm password, name, last name, email, birthdate, nationality, residence address, phone number
- AC-01.2: System validates all required fields are filled
- AC-01.3: System validates email format
- AC-01.4: System validates password matches confirmation
- AC-01.5: System validates username is unique
- AC-01.6: System hashes password before storing
- AC-01.7: System creates user account and displays success message
- AC-01.8: System allows user to select role (Admin/Regular User) during registration

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-02: User Login
**As a** registered user
**I want to** log into my account
**So that** I can access my personalized features

**Priority**: High
**Dependencies**: FR-01

**Acceptance Criteria**:
- AC-02.1: System displays login form with username and password fields
- AC-02.2: System validates credentials against stored (hashed) passwords
- AC-02.3: System creates user session upon successful login
- AC-02.4: System redirects admin users to admin dashboard
- AC-02.5: System redirects regular users to search page
- AC-02.6: System displays error message for invalid credentials
- AC-02.7: System prevents access to protected pages for unauthenticated users

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-03: User Logout
**As a** logged-in user
**I want to** log out of my account
**So that** I can secure my session

**Priority**: High
**Dependencies**: FR-02

**Acceptance Criteria**:
- AC-03.1: System displays logout link/button on all pages when user is logged in
- AC-03.2: System destroys user session upon logout
- AC-03.3: System redirects user to home page after logout
- AC-03.4: System prevents access to protected pages after logout

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-04: Password Change
**As a** logged-in user
**I want to** change my password
**So that** I can maintain account security

**Priority**: Medium
**Dependencies**: FR-02

**Acceptance Criteria**:
- AC-04.1: System displays password change form with current password, new password, and confirm new password fields
- AC-04.2: System validates current password is correct
- AC-04.3: System validates new password matches confirmation
- AC-04.4: System validates new password is different from current password
- AC-04.5: System hashes new password before storing
- AC-04.6: System displays success message
- AC-04.7: System requires re-login after password change

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-05: Account Deletion
**As a** logged-in user
**I want to** delete my account
**So that** I can remove my data from the system

**Priority**: Medium
**Dependencies**: FR-02

**Acceptance Criteria**:
- AC-05.1: System displays account deletion option in user settings
- AC-05.2: System prompts for confirmation before deletion
- AC-05.3: System requires password verification
- AC-05.4: System deletes user account and all associated data
- AC-05.5: System logs user out after deletion
- AC-05.6: System displays confirmation message
- AC-05.7: Deleted username becomes available for registration

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

### Epic 2: Trip Management - Admin (EP-02)

#### FR-06: Create Trip
**As an** admin
**I want to** create a new trip offering
**So that** users can search and book tickets

**Priority**: High
**Dependencies**: FR-02

**Acceptance Criteria**:
- AC-06.1: System displays trip creation form with fields: picture, transportation mean (plane/bus/train), source city, destination city, departure time, arrival time, price, dates, number of available tickets
- AC-06.2: System validates all required fields
- AC-06.3: System automatically calculates trip duration from departure and arrival times
- AC-06.4: System allows multiple dates to be specified for recurring trips
- AC-06.5: System saves trip to database
- AC-06.6: System displays success message with trip details
- AC-06.7: System allows admin to add trip picture/image

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-07: View Past Trips (Admin)
**As an** admin
**I want to** view trips I created that already happened
**So that** I can review historical data

**Priority**: Medium
**Dependencies**: FR-06

**Acceptance Criteria**:
- AC-07.1: System displays list of admin's past trips (date has passed)
- AC-07.2: System shows basic trip information in list (source, destination, date, transportation)
- AC-07.3: System allows admin to click on trip to view full details
- AC-07.4: System displays read-only trip details page
- AC-07.5: Past trips are ordered by date (most recent first)

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-08: View Future Trips (Admin)
**As an** admin
**I want to** view trips I created that haven't happened yet
**So that** I can manage upcoming offerings

**Priority**: High
**Dependencies**: FR-06

**Acceptance Criteria**:
- AC-08.1: System displays list of admin's future trips (date hasn't passed)
- AC-08.2: System shows basic trip information in list
- AC-08.3: System allows admin to click on trip to view full details
- AC-08.4: System provides edit and delete options for each trip
- AC-08.5: Future trips are ordered by date (soonest first)

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-09: Update Trip
**As an** admin
**I want to** update a future trip's information
**So that** I can correct errors or change details

**Priority**: High
**Dependencies**: FR-08

**Acceptance Criteria**:
- AC-09.1: System displays trip edit form pre-filled with current values
- AC-09.2: System allows admin to modify any trip field
- AC-09.3: System validates all required fields
- AC-09.4: System recalculates duration if times are changed
- AC-09.5: System saves updates to database
- AC-09.6: System displays success message
- AC-09.7: System only allows editing of future trips

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-10: Delete Trip
**As an** admin
**I want to** delete a future trip
**So that** I can remove offerings that won't happen

**Priority**: High
**Dependencies**: FR-08

**Acceptance Criteria**:
- AC-10.1: System displays delete option on future trips
- AC-10.2: System prompts for confirmation before deletion
- AC-10.3: System deletes trip from database
- AC-10.4: System displays success message
- AC-10.5: System only allows deletion of future trips
- AC-10.6: Deleted trips no longer appear in search results

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-11: Price Recommendation
**As an** admin
**I want to** get a recommended price when creating/updating a trip
**So that** I can price competitively

**Priority**: Medium
**Dependencies**: FR-06

**Acceptance Criteria**:
- AC-11.1: System displays "Get Price Recommendation" button on trip form
- AC-11.2: System searches database for similar trips (same transportation and similar duration)
- AC-11.3: System calculates average price of similar trips
- AC-11.4: System displays recommended price to admin
- AC-11.5: Admin can choose to use or ignore recommendation
- AC-11.6: System shows "No similar trips found" if no matches exist

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

### Epic 3: Trip Search & Booking - Regular User (EP-03)

#### FR-12: Search Trips
**As a** regular user
**I want to** search for trips by source and destination
**So that** I can find travel options

**Priority**: High
**Dependencies**: FR-02, FR-06

**Acceptance Criteria**:
- AC-12.1: System displays search form with source and destination city fields
- AC-12.2: System validates both fields are filled
- AC-12.3: System searches database for matching future trips
- AC-12.4: System displays list of results
- AC-12.5: Past trips are excluded from results
- AC-12.6: Search box is accessible from all pages when user is logged in

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-13: Filter Trips
**As a** regular user
**I want to** filter search results
**So that** I can narrow down options

**Priority**: High
**Dependencies**: FR-12

**Acceptance Criteria**:
- AC-13.1: System provides filter options: price range, duration range, departure time, arrival time
- AC-13.2: System applies filters to search results in real-time
- AC-13.3: System shows number of results matching filters
- AC-13.4: System allows multiple filters simultaneously
- AC-13.5: System allows clearing/resetting filters

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-14: Sort Trips
**As a** regular user
**I want to** sort search results
**So that** I can find the best option for my needs

**Priority**: High
**Dependencies**: FR-12

**Acceptance Criteria**:
- AC-14.1: System provides sort options: price, trip duration
- AC-14.2: System allows ascending and descending order
- AC-14.3: System applies sort to current results
- AC-14.4: System maintains sort when filters are applied

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-15: Highlighted Results
**As a** regular user
**I want to** see the fastest, cheapest, and least polluting options highlighted
**So that** I can quickly identify the best choices

**Priority**: High
**Dependencies**: FR-12

**Acceptance Criteria**:
- AC-15.1: System displays special section above results list
- AC-15.2: System identifies fastest trip (shortest duration)
- AC-15.3: System identifies cheapest trip (lowest price)
- AC-15.4: System identifies best-value trip (lowest price)
- AC-15.5: System displays these three trips in highlighted section
- AC-15.6: These trips also appear in main results list
- AC-15.7: Same trip can appear in multiple highlighted categories

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-16: View Trip Details
**As a** regular user
**I want to** view full details of a trip
**So that** I can make an informed decision

**Priority**: High
**Dependencies**: FR-12

**Acceptance Criteria**:
- AC-16.1: System displays clickable trips in search results
- AC-16.2: System opens trip details page showing all information
- AC-16.3: System shows trip picture, transportation, cities, times, duration, price, dates, available tickets
- AC-16.4: System shows recommended trips section (up to 5 similar trips)
- AC-16.5: System highlights if user has already purchased ticket
- AC-16.6: System shows purchase button if tickets available

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-17: Purchase Ticket
**As a** regular user
**I want to** purchase a ticket for a trip
**So that** I can book my travel

**Priority**: High
**Dependencies**: FR-16

**Acceptance Criteria**:
- AC-17.1: System displays purchase button on trip details page
- AC-17.2: System validates trip is in the future
- AC-17.3: System validates tickets are available
- AC-17.4: System reduces available tickets by 1
- AC-17.5: System records purchase linked to user
- AC-17.6: System displays success message
- AC-17.7: System updates trip display to show user purchased ticket

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-18: Return Ticket
**As a** regular user
**I want to** return a purchased ticket
**So that** I can cancel my booking

**Priority**: Medium
**Dependencies**: FR-17

**Acceptance Criteria**:
- AC-18.1: System displays return option on purchased future trips
- AC-18.2: System validates trip hasn't happened yet
- AC-18.3: System prompts for confirmation
- AC-18.4: System increases available tickets by 1
- AC-18.5: System removes purchase record
- AC-18.6: System displays success message
- AC-18.7: Past trips cannot be returned

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-19: View Purchase History
**As a** regular user
**I want to** view my past and future purchased trips
**So that** I can track my bookings

**Priority**: High
**Dependencies**: FR-17

**Acceptance Criteria**:
- AC-19.1: System displays "My Trips" section accessible with one click
- AC-19.2: System shows two tabs: "Past Trips" and "Future Trips"
- AC-19.3: Past trips show completed bookings
- AC-19.4: Future trips show upcoming bookings
- AC-19.5: Future trips include return ticket option
- AC-19.6: System displays trip details for each booking

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-20: Full/Sold Out Trip Indication
**As a** regular user
**I want to** see which trips are sold out
**So that** I don't waste time on unavailable options

**Priority**: Medium
**Dependencies**: FR-12, FR-17

**Acceptance Criteria**:
- AC-20.1: System visually highlights trips with no remaining tickets
- AC-20.2: System uses different color/badge for sold out trips
- AC-20.3: System disables purchase button for sold out trips
- AC-20.4: System still displays sold out trips in search results

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

### Epic 4: Recommendations (EP-04)

#### FR-21: Trip Recommendations
**As a** regular user
**I want to** see similar trip recommendations
**So that** I can explore alternative options

**Priority**: Medium
**Dependencies**: FR-16

**Acceptance Criteria**:
- AC-21.1: System displays up to 5 recommended trips on trip details page
- AC-21.2: System calculates similarity based on source, destination, and price
- AC-21.3: System ranks trips by similarity score
- AC-21.4: System displays recommended trips in sidebar/section
- AC-21.5: System allows clicking recommendations to view their details

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

#### FR-22: Search History
**As a** regular user
**I want to** view my last 5 searches
**So that** I can quickly repeat recent searches

**Priority**: Medium
**Dependencies**: FR-12

**Acceptance Criteria**:
- AC-22.1: System stores last 5 search queries per user
- AC-22.2: System displays search history in accessible location
- AC-22.3: System allows clicking on previous search to execute it
- AC-22.4: System updates history with each new search
- AC-22.5: System maintains history across sessions

**INVEST Check**:
- [x] Independent
- [x] Negotiable
- [x] Valuable
- [x] Estimable
- [x] Small
- [x] Testable

---

### Epic 5: [Your Additional Feature 1] (EP-05)

#### FR-23: [Feature Name]
**As a** [role]
**I want to** [action]
**So that** [benefit]

**Priority**: [High/Medium/Low]
**Dependencies**: [List FR-XX dependencies]

**Acceptance Criteria**:
- AC-23.1: [Criterion]
- AC-23.2: [Criterion]
- [Add more as needed]

**INVEST Check**:
- [ ] Independent
- [ ] Negotiable
- [ ] Valuable
- [ ] Estimable
- [ ] Small
- [ ] Testable

---

### Epic 6: [Your Additional Feature 2] (EP-06)

#### FR-24: [Feature Name]
**As a** [role]
**I want to** [action]
**So that** [benefit]

**Priority**: [High/Medium/Low]
**Dependencies**: [List FR-XX dependencies]

**Acceptance Criteria**:
- AC-24.1: [Criterion]
- AC-24.2: [Criterion]
- [Add more as needed]

**INVEST Check**:
- [ ] Independent
- [ ] Negotiable
- [ ] Valuable
- [ ] Estimable
- [ ] Small
- [ ] Testable

---

## Non-Functional Requirements

### Security

#### NFR-01: Password Security
**Description**: All user passwords must be securely stored using Argon2 hashing algorithm

**Priority**: Critical
**Acceptance Criteria**:
- Passwords are never stored in plain text
- Argon2 hashing is used with appropriate parameters
- Passwords are hashed before database storage
- System cannot retrieve original passwords

---

#### NFR-02: Authentication Protocol
**Description**: System must use secure authentication protocols

**Priority**: Critical
**Acceptance Criteria**:
- Session tokens are securely generated
- Session data is encrypted
- Sessions expire after period of inactivity
- Logout properly destroys sessions

---

#### NFR-03: Authorization
**Description**: Unauthorized users cannot access protected resources

**Priority**: Critical
**Acceptance Criteria**:
- Unauthenticated users only see login and home page
- Admin features only accessible to admin users
- User features only accessible to regular users
- Direct URL access to protected pages is blocked

---

#### NFR-04: Data Privacy
**Description**: Users can only view their own data

**Priority**: Critical
**Acceptance Criteria**:
- Users cannot access other users' profiles
- Users cannot view other users' bookings
- Admins only see their own created trips
- Database queries are filtered by user ID

---

### Performance

#### NFR-05: Search Response Time
**Description**: Trip search results should load quickly

**Priority**: High
**Acceptance Criteria**:
- Search results display within 2 seconds
- Filter/sort operations complete within 1 second
- Database queries are optimized with indexes
- Page load times are acceptable

---

#### NFR-06: Concurrent Users
**Description**: System should handle multiple simultaneous users

**Priority**: High
**Acceptance Criteria**:
- System supports at least 50 concurrent users
- Database connection pooling is configured
- No data corruption with simultaneous bookings
- Ticket availability is accurately maintained

---

### Usability

#### NFR-07: User Interface
**Description**: Interface must be intuitive and easy to navigate

**Priority**: High
**Acceptance Criteria**:
- Navigation is consistent across pages
- Important actions are accessible within 3 clicks
- Forms provide clear validation feedback
- Error messages are user-friendly

---

#### NFR-08: Responsive Design
**Description**: Application should work on different screen sizes

**Priority**: Medium
**Acceptance Criteria**:
- Interface adapts to mobile screens
- Interface adapts to tablet screens
- Interface works on desktop browsers
- All features accessible on all devices

---

### Reliability

#### NFR-09: Data Integrity
**Description**: System must maintain data consistency

**Priority**: Critical
**Acceptance Criteria**:
- Database transactions are atomic
- Ticket counts cannot go negative
- Duplicate bookings are prevented
- Data relationships are maintained

---

#### NFR-10: Error Handling
**Description**: System handles errors gracefully

**Priority**: High
**Acceptance Criteria**:
- Application doesn't crash on errors
- Users see helpful error messages
- Errors are logged for debugging
- System recovers from failures

---

### Maintainability

#### NFR-11: Code Quality
**Description**: Code should be maintainable and well-documented

**Priority**: High
**Acceptance Criteria**:
- Code follows Elixir best practices
- Functions have clear names and purposes
- Complex logic includes comments
- Code is formatted consistently

---

#### NFR-12: Test Coverage
**Description**: All features must have automated tests

**Priority**: High
**Acceptance Criteria**:
- Each user story has acceptance tests
- Critical paths have unit tests
- BDD tests cover main workflows
- CI pipeline runs tests automatically

---

## Traceability Matrix

| FR ID | Sprint | Priority | Estimated Hours | Assigned To | Status |
|-------|--------|----------|-----------------|-------------|--------|
| FR-01 | 2 | High | 8 | TBD | Planned |
| FR-02 | 2 | High | 6 | TBD | Planned |
| FR-03 | 2 | High | 2 | TBD | Planned |
| FR-04 | 3 | Medium | 4 | TBD | Backlog |
| FR-05 | 3 | Medium | 4 | TBD | Backlog |
| FR-06 | 2 | High | 8 | TBD | Planned |
| ... | ... | ... | ... | ... | ... |

---

## Notes

### Assumptions
- Users have access to modern web browsers
- ChromeDriver available for browser testing
- PostgreSQL database is used
- English is the primary language

### Constraints
- Must use Elixir/Phoenix framework
- Must follow Scrum methodology
- 6 sprints total (1 week each)
- Minimum 4 user stories per sprint

### Risks
- Team unfamiliar with Elixir/Phoenix
- Time constraints with 1-week sprints
- Complexity of recommendation algorithms
- Browser testing setup complexity

---

## Approval

This requirements document should be reviewed and approved by:
- [ ] Product Owner
- [ ] Scrum Master
- [ ] Development Team
- [ ] Course Teacher/Supervisor

**Version History**:
- v1.0 - Initial draft - 31.10.2025
