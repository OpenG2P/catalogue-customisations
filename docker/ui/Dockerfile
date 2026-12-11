# Catalogue UI, customised: the catalogue's own UI (master-data-ui in the
# master-data-service repo) at the ref in ui-source.json, with ui-overrides/
# copied on top, built into the same kind of image as openg2p/master-data-ui.
#
# A built Next.js app is one compiled bundle and cannot be patched, so the UI is
# built again from the catalogue's source. The runtime stage is the same as the
# standard image's (port 3000, user nextjs, `node server.js`), so the
# openg2p-master-data chart runs this image without any change.
#
# Build context = repo root:
#   docker build -f docker/ui/Dockerfile -t <your-org>/catalogue-customisations-ui:local .

FROM node:20-alpine AS builder

RUN apk add --no-cache bash git

WORKDIR /build
COPY ui-source.json ./
COPY scripts/fetch-ui-source.sh scripts/apply-ui-overrides.sh ./scripts/

# Catalogue UI ref to build: a branch, tag or commit SHA. Empty: the ref in
# ui-source.json. CI resolves that ref to a commit SHA and passes it here, so
# the image records exactly which catalogue commit it was built from.
ARG CATALOGUE_UI_REF=
RUN bash scripts/fetch-ui-source.sh /build/app "${CATALOGUE_UI_REF}"

COPY ui-protected-paths.txt ./
COPY ui-overrides ./ui-overrides
RUN bash scripts/apply-ui-overrides.sh /build/app

WORKDIR /build/app
ENV NEXT_TELEMETRY_DISABLED=1
RUN npm ci && npm run build

FROM node:20-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV PORT=3000
ENV HOSTNAME=0.0.0.0
ENV NEXT_TELEMETRY_DISABLED=1

RUN addgroup --system --gid 1001 nodejs \
    && adduser --system --uid 1001 nextjs

COPY --from=builder /build/app/public ./public
COPY --from=builder --chown=nextjs:nodejs /build/app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /build/app/.next/static ./.next/static
# Which catalogue source the image was built from (repo, ref, commit).
COPY --from=builder /build/app/.catalogue-ui-source ./.catalogue-ui-source

USER nextjs
EXPOSE 3000
CMD ["node", "server.js"]
