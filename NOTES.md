# Instrumentation Notes

The written half of this project. Replace each `<!-- TODO -->` with your
own answer, grounded in the spans and metrics you actually produced.

## The flame graph

Capture a flame graph of a slow endpoint (use your traces, or a profiler
like `rbspy` / `stackprof` on a real run). Paste or describe it here.

<!-- TODO -->

## Reading it

Where does the time go? Which span dominates, and is that the db, the
cache, or your own code? What would you change first, and what would you
expect the RED duration panel to show after?

<!-- TODO -->

## Span design

Why these span boundaries? What makes a span worth creating, and what
would too many (or too few) spans cost you in a real trace?

<!-- TODO -->
