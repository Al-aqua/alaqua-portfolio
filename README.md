# sv

Everything you need to build a Svelte project, powered by [`sv`](https://github.com/sveltejs/cli).

## Creating a project

If you're seeing this, you've probably already done this step. Congrats!

```sh
# create a new project
npx sv create my-app
```

To recreate this project with the same configuration:

```sh
# recreate this project
pnpm dlx sv@1.1.1 create --template minimal --types ts --add prettier eslint tailwindcss="plugins:typography" enhanced-img sveltekit-adapter="adapter:static" mdsvex paraglide="languageTags:en, ar+demo:no" ai-tools="ide:opencode" --install pnpm aqua-portfolio
```

## Adding features

Add features to your project with `sv add`:

```sh
npx sv add
```

For example, to add Tailwind CSS:

```sh
npx sv add tailwindcss
```

## Developing

Once you've created a project and installed dependencies with `npm install` (or `pnpm install` or `yarn`), start a development server:

```sh
npm run dev

# or start the server and open the app in a new browser tab
npm run dev -- --open
```

## Building

To create a production version of your app:

```sh
npm run build
```

You can preview the production build with `npm run preview`.

## Deployment (Docker / Coolify)

The image serves the static build with OpenResty and includes the
[CrowdSec nginx bouncer](https://github.com/crowdsecurity/cs-nginx-bouncer).

Runtime environment variables:

| Variable            | Default                | Description                                                                                             |
| ------------------- | ---------------------- | ------------------------------------------------------------------------------------------------------- |
| `CROWDSEC_API_KEY`  | _(unset)_              | Bouncer API key from `cscli bouncers add ...`. If unset, the container starts with the bouncer disabled. |
| `CROWDSEC_LAPI_URL` | `http://crowdsec:8080` | CrowdSec Local API URL reachable from the container.                                                    |

The bouncer config is generated from these values at startup. To use a custom
config instead, mount it at `/etc/crowdsec/bouncers/crowdsec-nginx-bouncer.conf`.

Upstream bouncer versions are pinned with the `CROWDSEC_NGINX_BOUNCER_VERSION`
and `CROWDSEC_LUA_BOUNCER_VERSION` build args in the `Dockerfile`.
