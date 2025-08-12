# mlUV

- a little cli for visualizing the UV strength of locations, made to learn ML.
    + added complexity of chaining api calls because I won't give my email for a "free" api key.
- it uses your timezone to set the time, so if you pass a city in that is not where you are the uv index will correspond to your local time at that city.
    + ie if it's 5pm in Denver and I pass in "New_York" it'll show me 7pm in New York as 5pm.
- inputs
    + `-l` : string -> city, always needed. Sometime's it's all you need. ie Athens defaults to Athens, Georgia, US.
    + `-c` : string -> country, needed for more specificity. ie `-l Athens -c GR` for Athens, Greece.
    + `-h` : int -> number of hours in the future to show. ie `-h 5` will show you the current uv index and the uv index for the next 5 hours.
    + `-s` : int -> how much to scale (how big to make the bars) for graphing. default is `4`.
    + `-help` | `--help` -> print help menu

# API's

- don't want to pay for an API so I'm using
- **openstreetmap**
    - ex `https://nominatim.openstreetmap.org/search?q=Denver,US&format=json&limit=1`
    - needs city + country code
- **currentuvindex**
    - ex `https://currentuvindex.com/api/v1/uvi?latitude=40.6943&longitude=-73.9249`
    - needs latitude + longitude
