import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    anonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'));
  runApp(const NaijaDailyApp());
}
class NaijaDailyApp extends StatelessWidget {
  const NaijaDailyApp({super.key});
  @override Widget build(BuildContext c)=>MaterialApp(
    title:'NAIJA DAILY',
    theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFF0B4D2E)),useMaterial3:true),
    home:const HomeShell());
}
class HomeShell extends StatefulWidget{const HomeShell({super.key});@override State<HomeShell> createState()=>_S();}
class _S extends State<HomeShell>{int i=0;@override Widget build(BuildContext c)=>Scaffold(
  appBar:AppBar(title:const Text('NAIJA DAILY'),actions:[IconButton(icon:const Icon(Icons.notifications),onPressed:(){})]),
  body:const Center(child:Text('PriceCheck: search products, compare markets.\nNo prices shown until community/verified reports exist.',textAlign:TextAlign.center)),
  bottomNavigationBar:NavigationBar(selectedIndex:i,onDestinationSelected:(v)=>setState(()=>i=v),destinations:const[
    NavigationDestination(icon:Icon(Icons.home),label:'Home'),
    NavigationDestination(icon:Icon(Icons.explore),label:'Explore'),
    NavigationDestination(icon:Icon(Icons.add_circle),label:'Submit'),
    NavigationDestination(icon:Icon(Icons.bookmark),label:'Saved'),
    NavigationDestination(icon:Icon(Icons.person),label:'Profile')]));
}
