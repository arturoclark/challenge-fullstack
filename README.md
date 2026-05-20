# Full-Stack Engineering Challenge

At Peek, we build software for tour and activity operators to run their businesses. One essential feature is the back-office where operators schedule events, view bookings, and track how full their tours are on any given day.

This challenge uses the same tech stack we use at Peek including **TypeScript with Ember.js** for the frontend and **Elixir / Phoenix / GraphQL / PostgreSQL** for the backend. If any of these technologies are unfamiliar to you, see the Learn More section at the bottom of this README.

For this challenge, we would like for you to add some functionality to an app we have prepared for you. Whether you are new to Ember/Elixir or an expert, we hope you'll enjoy jumping right in without having to deal with the scaffolding of the new apps. The domain and challenges are similar to the types of problems we have had to solve here at Peek, and we believe working on this challenge will give insight into the types of technical tasks you might face as a full-stack developer here.

## Format

- **Kickoff (15 min):** We'll walk you through this repository, the existing code, and what we're asking you to build. You'll clone this repo locally (you'll send your solution to us at the end).
- **Challenge (90 minutes):** You have 90 minutes to implement as much of the PRD as you can. Cameras off, no screen sharing required. We'll be on the call with you (cameras off) and available in case you have any questions.
- **Debrief (45 min):** After the session, we'll turn our cameras on, have you screen share, and talk through your solution: what you did and why, assumptions you made, anything you wish you had more time for, etc.

Push up your solution to **your own Github** (NOT to this repo) and follow the Submission instructions below. If you don't get the chance to do this on the call, please do so afterward and send it to the recruiting coordinator after the call ends.

## How We Expect You to Work

This is an AI-first engineering exercise — you are required to use AI tools. We want to see how you use them and the choices you make along the way. You'll use Peek's Claude account for this.

## The Challenge

We're giving you a **Product Requirements Document (PRD)** instead of a list of tasks.

**Read it here: [docs/PRD.md](docs/PRD.md)**

The PRD describes a new feature from the product team's perspective. Your job is to read it, decide what to build and in what order, and implement it in this scaffold.

There are intentional gaps and open questions in the PRD, just like in real product work. Use your judgment. If something is ambiguous, make a decision and move on; note your assumptions in your submission.

> **Don't try to build everything.** The PRD describes more than 2 hours of work even with AI. A focused, working slice with sound design decisions beats a half-built everything. We care more about the quality of your judgment than the quantity of your output.

## Submission

1. Create your own **private GitHub repo** (do not fork this one) and share access with `cdeeter` and `ChrisJol`.
2. Make logical, incremental commits so we can follow your progression.
3. Include a `NOTES.md` in the root of your repo covering:
   - **Assumptions:** Decisions you made where the PRD was ambiguous.
   - **Prioritization:** What you built, what you skipped, and why.
   - **Trade-offs:** What you'd do differently with more time.

---

# The Existing Codebase

The client folder is setup to use **Ember.js and TypeScript** and **apollo-ember-client** library for GraphQL.
The server app is setup to use **Elixir** with Phoenix framework and Absinthe for GraphQL.
We use PostgreSQL and it is included in the docker-compose if you want to use it.

| Layer            | Technology                                         |
| ---------------- | -------------------------------------------------- |
| Frontend         | Ember.js 6.12, TypeScript, Tailwind, Apollo Client |
| Backend          | Elixir 1.18, Phoenix 1.7, Absinthe (GraphQL), Ecto |
| Database         | PostgreSQL 16                                      |
| Build            | pnpm, mix                                          |
| Containerization | Docker, Docker Compose (optional)                  |

## Existing GraphQL Schema

### Queries

| Query    | Description          |
| -------- | -------------------- |
| `events` | Get a list of events |

### Types

**Event**

- `id` (ID!)
- `start` (NaiveDateTime!)
- `duration` (Int!)
- `title` (String!)
- `bookings` ([Booking!]!)

**Booking**

- `first_name` (String!)
- `last_name` (String!)

### Available Context Functions

The server has additional context functions available but not yet exposed via GraphQL:

- `Peek.Bookings.create_booking/2` - Create a booking for an event
- `Peek.Bookings.get_bookings/1` - Get bookings for an event (already used in Event.bookings resolver)

### Server (`server/`)

A Phoenix 1.7 / Elixir 1.18 application with:

- `Event` and `Booking` Ecto schemas
- `Event` and `Booking` contexts with existing business logic
- Absinthe GraphQL schema with queries and mutations
- GraphQL subscriptions support
- A data seeder that populates sample events (run with `mix run priv/repo/seeds.exs`)
- Docker Compose setup for PostgreSQL + app

### Client (`client/`)

An Ember 6.12 application using TypeScript with:

- `ApolloService` for GraphQL calls to the Absinthe API
- An index route with event display
- Basic routing and component structure

## Setup

### Server Setup

With docker (or Orbstack), You can run the server by running:
(create, migrate, seeding in done in entrypoint.sh)

```sh
cd server
docker-compose build
docker-compose up
```

To make changes to the server, it is easier to run it locally. You will need to have hex/postgres/phoenix installed to run the following commands.
To start your Local Phoenix server:

- Install dependencies with `mix deps.get`
- Compile the project and its dependencies with `mix compile`
- Create and migrate your database with `mix ecto.setup` (alternatively you can also run `mix ecto.create` `mix ecto.migrate` and seeds events with `mix run priv/repo/seeds.exs`)
- Start Phoenix endpoint with `mix phx.server`

The app is expecting PGHOST to be set in an system var or defaults to localhost. Depending of your config you might need to export PGHOST or update some values. You can find the config used here: `server/config/config.exs`

When this is running you should be able to go to: http://localhost:4000/graphiql and try to query a list of events
Gql main endpoint is available at: http://localhost:4000/api/
CORS is enabled for http://localhost:4200/ (ember default url). If needed you can update CORS in `server/lib/peek_web/router.ex`

**Running Tests**

- `mix test` - Run all Elixir/Phoenix tests

### Client

You will need the following things properly installed on your computer.

- [pnpm](https://pnpm.io/)
- [Ember CLI](https://ember-cli.com/)
- [Google Chrome](https://google.com/chrome/)

**Local Installation:**

- `cd client`
- `pnpm install`
- `pnpm install -g ember-cli`

**Running / Development**

- `pnpm start` or `ember serve`
- Visit your app at [http://localhost:4200](http://localhost:4200).
- Visit your tests at [http://localhost:4200/tests](http://localhost:4200/tests).

**Running Tests**

- `pnpm test` - Run all Ember tests and linting (ESLint, Prettier, Stylelint, Template Lint)
- `pnpm test:ember` - Run Ember tests only
- `pnpm run lint:js` - Run ESLint
- `pnpm run lint:js:fix` - Fix ESLint issues automatically
- `pnpm run lint:fix` - Fix all linting issues automatically

## Learn more

Learn more about Phoenix/Elixir:

- [Elixir](https://elixir-lang.org/)
- [Phoenix](https://www.phoenixframework.org/)
- [Elixir documentation & guides](https://hexdocs.pm/elixir/introduction.html)

Learn more about Ember, TypeScript, and Tailwind:

- [ember.js](https://emberjs.com/)
- [ember-cli](https://ember-cli.com/)
- [TypeScript](https://www.typescriptlang.org/)
- [Ember with Typescript guides](https://guides.emberjs.com/release/typescript/)
- [Tailwind CSS](https://tailwindcss.com/)

Learn more about GraphQL:

- [GraphQL](https://graphql.org/learn/)
- [Absinthe documentation](https://hexdocs.pm/absinthe)

Learn more about some tools:

- [pnpm](https://pnpm.io/)
- [Docker](https://docker.com/)
- [Orbstack](https://orbstack.dev/)
- [mise](https://mise.jdx.dev/) - runtime version manager
- [asdf](https://asdf-vm.com/) - alternative runtime version manager
- [Bruno API Client](https://www.usebruno.com/)

## Questions?

We'll be on the Zoom call muted with camera off throughout the session — unmute if you have a question or hit a blocker. We're happy to screen share if that's helpful.
