open Cohttp_lwt_unix
open Cohttp
open Ppx_yojson_conv_lib.Yojson_conv.Primitives

(* infix operator for Lwt binding *)
let ( let* ) = Lwt.bind

(* location details *)
type location = {
  lat : string; 
  lon : string;
  display_name : string
}
[@@deriving yojson][@@yojson.allow_extra_fields]

(* uv reading for a given time *)
type uvi = {
  time : string;
  uvi: float
}
[@@deriving yojson][@@yojson.allow_extra_fields]

(* uv details *)
type uv = {
  now : uvi; 
  history: uvi list;
  forecast: uvi list
}
[@@deriving yojson][@@yojson.allow_extra_fields]

(* build location api call string *)
let build_loc city country =
  String.concat "" ["https://nominatim.openstreetmap.org/search?q="; city; ","; country; "&format=json&limit=1"]

(* build uv api call string *)
let build_uv loc =
  String.concat "" ["https://currentuvindex.com/api/v1/uvi?latitude="; loc.lat; "&longitude="; loc.lon]

(* make api get request *)
let api_get api =
  let* (resp, body) = Client.get (Uri.of_string api) in
  let resp_code = resp |> Response.status |> Code.code_of_status in
  match resp_code with
  | 200 -> let* json_string = Cohttp_lwt.Body.to_string body in Lwt.return (Some json_string)
  | _ -> let* () = Lwt_io.printf "%d\n" resp_code in Lwt.return None

(* parse location json response *)
let parse_loc json =
  try
    let parsed =
      json
      |> Yojson.Safe.from_string
      |> function (* singleton list is returned *)
        | `List (hd :: _) -> location_of_yojson hd
        | _ -> failwith "Invalid JSON Structure" in
    Some parsed
  with 
    | Ppx_yojson_conv_lib.Yojson_conv.Of_yojson_error (exc, _) ->
        let _ = print_endline (Printexc.to_string exc) in
        None
    | Failure msg ->
        let _ = print_endline ("Parse error: " ^ msg) in
        None

(* parse uv json response *)
let parse_uv json =
  try
    let parsed =
      json
    |> Yojson.Safe.from_string
    |> uv_of_yojson in
    Some parsed
  with Ppx_yojson_conv_lib.Yojson_conv.Of_yojson_error (exc, _) ->
    let _ = print_endline (Printexc.to_string exc) in
    None

(* uv api call *)
let ping_uv_api api =
  let* uv_res = api_get api in
  match uv_res with
  | None -> let* () = Lwt_io.printf "Bad request\n" in Lwt.return None
  | Some s_json ->
      let uv_parse = parse_uv s_json in
      match uv_parse with
      | Some uv ->
          Lwt.return (Some uv)
      | None ->
          let* () = Lwt_io.printf "Failed to get UV data\n" in
          Lwt.return None

(* location api call *)
let ping_location_api api =
  let* loc_res = api_get api in
  match loc_res with
  | None -> let* () = Lwt_io.printf "Bad request\n" in Lwt.return None
  | Some s_json ->
      let loc_parse = parse_loc s_json in
      match loc_parse with
      | Some loc ->
          let* () = Lwt_io.printf "[%s]\n" loc.display_name in
          Lwt.return (Some loc)
      | None -> let* () = Lwt_io.printf "did not get it \n" in
      Lwt.return None

(* visualize uv index *)
let view_uv (uvi: float) scale =
  let scaled = (Int.of_float (uvi *. (Float.of_int scale))) in
  if scaled > 0 then 
    String.make scaled '#' ^ " "
  else
    ""

(* lwt main function *)
let main city country hours scale =
  (* get local time *)
  let time = Unix.localtime (Unix.time ()) in
  let hour = time.tm_hour in
  (* get cli args *)
  let loc_api = (build_loc city country) in
  let* loc = ping_location_api loc_api in
  match loc with
  | None -> Lwt.return_unit
  | Some l ->
      let uv_api = build_uv l in
      let* uv = ping_uv_api uv_api in
      match uv with
      | Some uv_res -> 
          (* check for current index or forecast *)
          if hours > 0 then
            Printf.printf "| %d:00\t|>%s%.2f\n"
              hour (view_uv uv_res.now.uvi scale) uv_res.now.uvi
          else
            Printf.printf "current uv index -> %.2f\n"
              uv_res.now.uvi;
          List.iteri (* print future uv indexes *)
            (fun i x ->
              if i < hours then
                Printf.printf "| %d:00\t| %s%.2f\n"
                  ((i+1+hour) mod 24) (view_uv x.uvi scale) x.uvi)
            uv_res.forecast;
          Lwt.return_unit
      | None ->
          Lwt.return_unit

(* setup CLI *)
let usage_msg = "Usage: mluv -l <city> -c <country> -h <hours> -s <scale>"
let city = ref ""
let country = ref ""
let hours = ref 0
let scale = ref 5
let speclist =
  [("-l", Arg.Set_string city, "Set city");
   ("-c", Arg.Set_string country, "Set country");
   ("-h", Arg.Set_int hours, "Set hours to show");
   ("-s", Arg.Set_int scale, "Set scale for graph")]
let anon_fun _ = () (* no unamed arguments *)

(* run main *)
let () =
  Arg.parse speclist anon_fun usage_msg;
  match !city with
  | "" -> Printf.printf "Please give a city.\n"
  | _ -> Lwt_main.run (main !city !country !hours !scale)
