import 'dart:async';
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/cupertino.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

void main(){
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  List<LatLng> route = [];
  bool isLock = true;
  MapController _map = MapController();
  Future<void> getCoordinates() async {
    //function that gets the current coordinates
    await Geolocator.requestPermission();
    Position bsit3a = await Geolocator.getCurrentPosition();
    print(bsit3a.longitude);
    print(bsit3a.latitude);
    List<LatLng> tempRoute = [];
    try {
      final uri = "https://router.project-osrm.org/route/v1/driving/${bsit3a.longitude},${bsit3a.latitude};125.181595,6.119331?overview=full&geometries=geojson";
      final response = await http.get(
          Uri.parse(uri)
      );
      final data = jsonDecode(response.body);
      print(data);
      List<dynamic> coords = data["routes"][0]["geometry"]["coordinates"];
      for (int i = 0; i < coords.length; i++){
        tempRoute.add(LatLng(coords[i][1], coords[i][0]));
      }

      setState(() {
        route = tempRoute;
      });
      Timer.periodic(Duration(microseconds: 1000), (timer){
        if (tempRoute.length > 1){
          tempRoute.removeLast();
          setState(() {
            route = tempRoute;
          });
        } else {
          timer.cancel();
        }
      });
    } catch (e) {
      showCupertinoDialog(context: context, builder: (context){
        return CupertinoAlertDialog(
          title: Text("No Internet Connection"),
          actions: [
            CupertinoButton(child: Text('Retry'), onPressed: (){
              getCoordinates();
            })
          ],
        );
      });
    }
  }

  @override
  void initState() {
    getCoordinates();
    super.initState();
  }
  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      theme: CupertinoThemeData(
        brightness: Brightness.dark
    ),
      debugShowCheckedModeBanner: false,
      home: CupertinoPageScaffold(child: (route.isNotEmpty) ? Stack(
        children: [
          FlutterMap(
              mapController: _map,
              options: MapOptions(
                  initialCenter: route.last,
                  initialZoom: 6

              ),
              children: [
                //Tile Layer
                TileLayer(
                  urlTemplate: "https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png",
                  userAgentPackageName: "com.xyna.delivery",
                ),
                //Polyline Layer
                PolylineLayer(polylines: [
                  Polyline(points: route, strokeWidth: 5, color: CupertinoColors.systemPink)
                ])
                //Marker Layer
              ]),
          MarkerLayer(markers: [
            Marker(point: (route.length == route.last)? route.last : route.first, child: Icon(CupertinoIcons.location_solid, color: CupertinoColors.white,)),
            Marker(point: route.last, child: Icon(CupertinoIcons.car_detailed, color: CupertinoColors.white,))
          ]),
        Positioned(
          bottom: 29,
          right: 0,
          child: Column(
            children: [
              CupertinoButton(child: Icon(CupertinoIcons.lock_fill, color: CupertinoColors.white,), onPressed: (){
                setState(() {
                  isLock = !isLock;
                });
                if (isLock){

                  print(isLock);
                  Timer.periodic(Duration(microseconds: 10000), (timer){
                    _map.move(route.last, 10);
                    if (!isLock){
                      _map.move(route.last, 6);
                      timer.cancel();
                    }
                  });
                }

              }),
              CupertinoButton(child: Icon(CupertinoIcons.location_fill), onPressed: (){
                _map.move(route.last, 10);
              }),
            ],
          ),
        ),
          
        ],
      ) : Center(child: CupertinoActivityIndicator(),)
      ),
      );
  }
}
