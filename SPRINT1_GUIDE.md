# Sprint 1 Deliverables Guide

## Objective
Set up the process, environment, and tools. Familiarize with the project and identify functional and non-functional requirements.

## What Has Been Completed

### 1. Environment Setup ✓
- Phoenix 1.8 project initialized
- PostgreSQL database configured
- Test environment configured with ExUnit and Hound (Browser Testing)
- GitLab CI/CD pipeline configured
- Dependencies added including pbkdf2_elixir for secure password storage

### 2. Project Files Created/Modified ✓
- `mix.exs` - Added testing dependencies (hound, pbkdf2_elixir)
- `config/test.exs` - Configured for browser testing with server enabled
- `test/test_helper.exs` - Added Hound startup
- `.gitlab-ci.yml` - CI/CD pipeline configuration
- `README.md` - Comprehensive project documentation
- This guide: `SPRINT1_GUIDE.md`

**Note**: WhiteBread (BDD framework) was initially added but removed due to compatibility issues with Elixir 1.18. We can add an alternative BDD framework (like Wallaby) in Sprint 2 if needed.

## Next Steps (TODO Before Sprint 1 Checkpoint)

### 1. Install Dependencies
```bash
mix deps.get
```

### 2. Set Up GitLab Repository
- Create a GitLab repository (recommended: https://gitlab.cs.ut.ee/)
- Add all team members and teachers
- Push initial code (you'll handle this)

### 3. Requirements Analysis
Create a requirements document (`REQUIREMENTS.md`) containing:

#### Functional Requirements (User Stories)
Format: "As a [role], I want to [action], so that [benefit]."

Example structure:
- **Epic: User Management**
  - FR-01: User Registration
  - FR-02: User Login/Logout
  - FR-03: Password Management
  - FR-04: Account Deletion

- **Epic: Trip Management (Admin)**
  - FR-05: Create Trip
  - FR-06: View Past Trips
  - FR-07: View Future Trips
  - FR-08: Update Trip
  - FR-09: Delete Trip
  - FR-10: Price Recommendation

- **Epic: Trip Search & Booking (User)**
  - FR-11: Search Trips
  - FR-12: Filter Trips
  - FR-13: Sort Trips
  - FR-14: View Highlighted Results (fastest, cheapest, least polluting)
  - FR-15: Purchase Ticket
  - FR-16: Return Ticket
  - FR-17: View Purchase History

- **Epic: Recommendations**
  - FR-18: Trip Recommendations
  - FR-19: Search History

- **Epic: Additional Features**
  - FR-20: [Your team's proposed feature 1]
  - FR-21: [Your team's proposed feature 2]

#### Non-Functional Requirements
Examples:
- NFR-01: Security - Passwords must be hashed using PBKDF2 or similar secure algorithm
- NFR-02: Security - Use secure authentication protocols
- NFR-03: Authorization - Unauthorized users cannot access protected pages
- NFR-04: Performance - Search results should load within 2 seconds
- NFR-05: Usability - Interface must be intuitive and easy to navigate

Each user story should include:
- Unique identifier (FR-XX, NFR-XX)
- Priority (High/Medium/Low)
- Acceptance criteria
- Dependencies (if any)
- Time estimate (for Sprint 2 stories)

Apply INVEST criteria to each story:
- **I**ndependent
- **N**egotiable
- **V**aluable
- **E**stimable
- **S**mall
- **T**estable

### 4. Scrum Checklist
Create `SCRUM_CHECKLIST.md` documenting:
- Which Scrum practices your team will follow
- Which practices you won't follow (with justification)
- Reference: https://www.crisp.se/wp-content/uploads/2012/05/Scrum-checklist.pdf

### 5. GitLab Project Management Setup

#### Create Milestones
- Sprint 1 (28.10-03.11)
- Sprint 2 (04.11-10.11)
- Sprint 3 (11.11-17.11)
- Sprint 4 (18.11-24.11)
- Sprint 5 (25.11-01.12)
- Sprint 6 (02.12-08.12)

#### Create Issues for Sprint 1
Example issues to create and close:
- [ ] Set up GitLab repository
- [ ] Configure CI/CD pipeline
- [ ] Install and configure Phoenix project
- [ ] Set up test environment (ExUnit + Hound)
- [ ] Identify functional requirements
- [ ] Identify non-functional requirements
- [ ] Create Scrum checklist
- [ ] Create product backlog
- [ ] Plan Sprint 2 backlog

For each issue:
- Assign to team member(s)
- Add time estimate
- Report actual time spent
- Link to milestone (Sprint 1)
- Close when completed

#### Create Product Backlog
For each functional/non-functional requirement:
- Create an issue in GitLab
- Add labels (enhancement, user-story, admin, user, etc.)
- Set priority
- Add description with user story format
- Add acceptance criteria
- Note dependencies
- Assign to appropriate sprint milestone

#### Plan Sprint 2 in Detail
For Sprint 2 issues specifically:
- Add detailed acceptance criteria
- Add time estimates
- Assign to team members
- Ensure minimum 4 user stories planned
- Add task breakdown if needed

### 6. Database Setup
```bash
mix ecto.create
mix ecto.migrate
```

### 7. Verify Tests Run
```bash
# Run all tests
mix test
```

### 8. Wiki Documentation
Create wiki pages for:
- Sprint 1 Planning Meeting summary
- Sprint 2 Planning Meeting summary
- Team agreements and working methods
- Definition of "Done"

## Verification Checklist

Before submitting Sprint 1:
- [ ] Code committed to GitLab repository
- [ ] CI pipeline running and passing
- [ ] All dependencies installed
- [ ] Database configured
- [ ] Tests configured and one simple test passing
- [ ] Requirements document created with all FR/NFR
- [ ] Scrum checklist completed
- [ ] Product backlog created in GitLab
- [ ] Sprint 1 milestone closed with all issues completed
- [ ] Sprint 2 milestone created with detailed planning
- [ ] Time reported on all Sprint 1 issues
- [ ] Wiki pages created for meetings

## Submission Links Template

When submitting Sprint 1, provide links to:
1. **Code repository**: `<your-gitlab-repo-url>`
2. **Requirements document**: `<link-to-REQUIREMENTS.md-or-wiki-page>`
3. **Scrum checklist**: `<link-to-SCRUM_CHECKLIST.md-or-wiki-page>`
4. **Product backlog**: `<your-gitlab-repo-url>/boards`
5. **Sprint 1 milestone**: `<your-gitlab-repo-url>/milestones/1`
6. **Sprint 2 milestone**: `<your-gitlab-repo-url>/milestones/2`

## Tips for Success

1. **Meet regularly**: Have daily standups and document them
2. **Use GitLab effectively**: Keep issues updated, use labels, link related issues
3. **Time tracking**: Be honest about time spent, it helps with future estimation
4. **Definition of Done**: Agree as a team what "done" means (e.g., code written, tested, reviewed, documented)
5. **Communication**: Use GitLab comments, wiki, and regular meetings
6. **Start early**: Don't wait until the deadline to push code
7. **Ask questions**: Contact your assigned teacher if anything is unclear

## Common Pitfalls to Avoid

- Not tracking time on issues
- Creating issues but not updating their status
- Not planning Sprint 2 in enough detail
- Missing acceptance criteria on user stories
- Not documenting meetings
- Forgetting to add teachers to GitLab
- Not configuring CI properly
- Not testing that the CI pipeline works

## Resources

- [GitLab Project Example](https://gitlab.cs.ut.ee/scott/test)
- [Scrum Checklist](https://www.crisp.se/wp-content/uploads/2012/05/Scrum-checklist.pdf)
- [Phoenix Framework](https://hexdocs.pm/phoenix)
- [ExUnit Testing](https://hexdocs.pm/ex_unit/ExUnit.html)
- [Hound Browser Testing](https://github.com/HashNuke/hound)

## Questions?

Contact your assigned teacher if you have questions about:
- Requirements interpretation
- GitLab setup
- CI/CD configuration
- Testing setup
- Sprint planning
