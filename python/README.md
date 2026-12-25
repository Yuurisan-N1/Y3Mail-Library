# y3mail for Python

Client libraries for the y3yuyuyo.my.id temp mail API, in Python,
JavaScript, and Ruby. One repo, three packages, all named y3mail.

Temp mail is receive only. Mail is kept 7 days, then it expires.

## Get an API key first

The library does not create an API key for you. You make your own key:

1. Open https://mail.y3yuyuyo.my.id
2. Connect GitHub.
3. Follow Yuurisan-N1 on GitHub.
4. In the API access section, click Generate API key and copy the key.
   It is shown only once. Generating a new key revokes the old one.

Your key only reads addresses owned by your GitHub account. Someone
else address answers 404. Unfollowing Yuurisan-N1 kills the key when
follow status is re-checked. Rate limits apply, see the web docs at
https://mail.y3yuyuyo.my.id/docs

API base: https://api.y3yuyuyo.my.id
Every call sends your key in the X-API-Key header.


Install from PyPI with pip install y3mail, or from this repo with pip install ./python

See the main README for examples and methods.
