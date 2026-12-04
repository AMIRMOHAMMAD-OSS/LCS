CodonTransformer Robot v0.2.6 can recover from a temporary provider failure during chat, a connection test, or a step in a longer operation. When the provider returns HTTP 503, Robot retries the failed request with the same provider and model. Work the app has already accepted is preserved.

The app makes up to two retries after a 503, with increasing delays. It honors a valid `Retry-After` value within a 15-second maximum wait and the original request timeout. A connection drop can use one retry, and each request has a maximum of three attempts in total. Authentication and quota errors are reported immediately. Retries may use provider credits.

To upgrade, press Ctrl+C in the terminal running Robot and wait for the prompt. The Windows instructions check that the port is free, verify the ZIP, and reuse your installed environment and model. [Windows upgrade commands](https://github.com/AMIRMOHAMMAD-OSS/LCS/blob/studio-v0.2.6/studio/README.md#upgrade-an-existing-installation)

[Download CodonTransformer Robot v0.2.6](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.6/ct2-studio-v0.2.6.zip)
