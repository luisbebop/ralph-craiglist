# Craigslist Clone - Implementation Plan

## Overview
Create a simple Craigslist-like classified ads website using Ruby/Sinatra in a single file with minimal dependencies.

## User Choices
- **Storage**: SQLite (persistent)
- **Authentication**: Simple email verification

## Tech Stack
- **Backend**: Ruby 3.4.5 + Sinatra 4.1.1
- **Frontend**: Inline HTML/CSS + jQuery (CDN)
- **Database**: SQLite3 (file-based, minimal setup)
- **Templates**: ERB (inline in the same file)

## Dependencies (Minimal)
```ruby
# Gemfile
source 'https://rubygems.org'
gem 'sinatra'
gem 'sqlite3'
gem 'rackup'
gem 'puma'

group :test do
  gem 'minitest'
  gem 'rack-test'
end
```

## File Structure
```
/ralph
  app.rb          # Single file containing all code
  Gemfile         # Dependencies
  ralph.db        # SQLite database (auto-created)
  seed.rb         # Seed data with Brazilian cities/ads
  test_app.rb     # Test suite
```

## Core Features

### 1. Categories (like Craigslist)
- community
- housing
- jobs
- for sale
- services
- gigs

### 2. Listings
- Title
- Description
- Category
- Price (optional)
- Contact email
- Location
- Created date
- Verified status (boolean)
- Verification token

### 3. Email Verification Flow
1. User submits listing with email
2. Listing created with `verified=false` and unique token
3. Page shows "verification link" (simulated - displays link on screen)
4. User clicks link to verify → listing becomes visible
5. Only verified listings appear in category/search

### 4. Homepage
- Display category navigation grid
- Show **10 most recent verified listings** across all categories
- Each listing shows: title, category, location, price (if set), time ago

### 5. Pages/Routes
| Route | Method | Description |
|-------|--------|-------------|
| `/` | GET | Homepage with categories + recent listings |
| `/category/:name` | GET | List verified ads in category |
| `/post` | GET | Form to create new listing |
| `/post` | POST | Submit new listing (returns verification link) |
| `/verify/:token` | GET | Verify listing by token |
| `/listing/:id` | GET | View single verified listing |
| `/search` | GET | Search verified listings |
| `/delete/:id/:token` | GET | Delete listing (with token) |

## Database Schema
```sql
CREATE TABLE IF NOT EXISTS listings (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL,
  price TEXT,
  email TEXT NOT NULL,
  location TEXT,
  verified INTEGER DEFAULT 0,
  token TEXT NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

## UI Design (Craigslist-inspired)
- White background
- Purple/blue links (#00c, visited: #609)
- Minimal styling, mostly text
- Simple tables/lists for navigation
- Arial font
- No CSS frameworks

## Implementation Steps

### Step 1: Create Gemfile ✅
Create with sinatra, sqlite3, rackup, puma gems

### Step 2: Create app.rb ✅
Single file containing:
1. **Requires and config** - Load gems, enable sessions
2. **Database setup** - SQLite schema with listings table
3. **Helper methods** - Generate tokens, format dates, time_ago
4. **Routes** - All routes listed above
5. **Inline templates** - ERB templates after `__END__`
   - `@@layout` - Main HTML wrapper with CSS
   - `@@index` - Homepage with category grid + recent listings
   - `@@category` - List of listings in category
   - `@@listing` - Single listing detail view
   - `@@post` - New listing form
   - `@@posted` - Success page with verification link
   - `@@verified` - Verification success page
   - `@@search` - Search results

### Step 3: Create seed.rb ✅
Script to populate database with 30 sample Brazilian listings (5 per category).

### Step 4: Create test_app.rb ✅
Minitest + Rack::Test suite covering all routes and edge cases.

## Seed Data (Brazilian Cities)

Populate database with sample listings for demo purposes.

#### Brazilian Cities (10)
- São Paulo, SP
- Rio de Janeiro, RJ
- Belo Horizonte, MG
- Salvador, BA
- Brasília, DF
- Curitiba, PR
- Fortaleza, CE
- Recife, PE
- Porto Alegre, RS
- Manaus, AM

#### Sample Listings (30 total - 5 per category)

**community**
1. "Grupo de corrida no Ibirapuera" - São Paulo, SP
2. "Aulas de violão grátis" - Rio de Janeiro, RJ
3. "Voluntários para ONG animal" - Curitiba, PR
4. "Encontro de fotógrafos" - Belo Horizonte, MG
5. "Clube do livro - reunião semanal" - Porto Alegre, RS

**housing**
1. "Apartamento 2 quartos - Copacabana" - Rio de Janeiro, RJ - R$ 2.500
2. "Kitnet mobiliada centro" - São Paulo, SP - R$ 1.200
3. "Casa 3 quartos com quintal" - Curitiba, PR - R$ 1.800
4. "Quarto em república estudantil" - Belo Horizonte, MG - R$ 600
5. "Cobertura duplex vista mar" - Salvador, BA - R$ 4.500

**jobs**
1. "Desenvolvedor Ruby Pleno" - São Paulo, SP - R$ 8.000
2. "Designer UX/UI remoto" - Brasília, DF - R$ 6.000
3. "Gerente de restaurante" - Fortaleza, CE - R$ 3.500
4. "Professor de inglês" - Recife, PE - R$ 2.500
5. "Motorista de aplicativo" - Manaus, AM - R$ 3.000

**for sale**
1. "iPhone 14 Pro seminovo" - São Paulo, SP - R$ 4.500
2. "Sofá 3 lugares cinza" - Rio de Janeiro, RJ - R$ 800
3. "Bicicleta speed carbono" - Curitiba, PR - R$ 3.200
4. "Geladeira frost free" - Salvador, BA - R$ 1.500
5. "Violão Takamine usado" - Porto Alegre, RS - R$ 2.000

**services**
1. "Eletricista 24 horas" - São Paulo, SP
2. "Faxineira diarista" - Rio de Janeiro, RJ
3. "Personal trainer domicílio" - Brasília, DF
4. "Aulas particulares matemática" - Belo Horizonte, MG
5. "Fotógrafo eventos" - Fortaleza, CE

**gigs**
1. "Freelancer edição de vídeo" - São Paulo, SP - R$ 150/hora
2. "Garçom para evento" - Rio de Janeiro, RJ - R$ 200/dia
3. "Montador de móveis" - Curitiba, PR - R$ 100/móvel
4. "DJ para festa" - Salvador, BA - R$ 500/evento
5. "Pintor residencial" - Recife, PE - R$ 80/m²

All seed listings are pre-verified (`verified=1`) so they appear immediately.

## Automated Tests

Use Minitest + Rack::Test for HTTP testing.

#### Test Cases

**Homepage Tests**
- `test_homepage_loads` - GET `/` returns 200
- `test_homepage_shows_categories` - All 6 categories displayed
- `test_homepage_shows_recent_listings` - Recent verified listings appear

**Category Tests**
- `test_category_page_loads` - GET `/category/jobs` returns 200
- `test_category_shows_only_verified` - Unverified listings not shown
- `test_category_filters_correctly` - Only listings from that category

**Posting Tests**
- `test_post_form_loads` - GET `/post` returns 200
- `test_create_listing` - POST `/post` creates unverified listing
- `test_create_listing_returns_verification_link` - Token link displayed
- `test_required_fields_validation` - Missing title/email returns error

**Verification Tests**
- `test_verify_valid_token` - GET `/verify/:token` marks listing verified
- `test_verify_invalid_token` - Invalid token returns 404
- `test_verified_listing_appears` - After verification, listing visible

**Listing Detail Tests**
- `test_listing_detail_loads` - GET `/listing/:id` returns 200
- `test_unverified_listing_not_accessible` - Returns 404

**Search Tests**
- `test_search_finds_matching` - Query matches title/description
- `test_search_only_verified` - Unverified listings not in results
- `test_search_empty_query` - Returns all verified listings

**Delete Tests**
- `test_delete_with_valid_token` - Listing removed
- `test_delete_invalid_token` - Returns error

#### Running Tests
```bash
ruby test_app.rb
# or
bundle exec ruby test_app.rb
```

## Manual Verification
1. `bundle install`
2. `ruby seed.rb` (populate sample data)
3. `ruby app.rb`
4. Visit http://localhost:4567
5. Test flow:
   - Homepage shows categories + recent Brazilian listings
   - Browse categories → see pre-seeded listings
   - Post a new listing → get verification link
   - Click verification link → listing verified
   - Search for "São Paulo" → find matching listings
   - View listing detail
