import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constant.dart';
import 'package:flutter_movie_app/models/movie_model.dart';
import 'package:flutter_movie_app/pages/movie_details.dart';

class MovieCard extends StatelessWidget {
  final MovieModel movieModel;
  const MovieCard({required this.movieModel, super.key});

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context)=>MovieDetails(movieModel: movieModel,))),
      child: Container(
                                      margin: EdgeInsets.all(10),
                                      child: Column(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(20),
                                            child: Image.network(
                                              '${AppConstants.baseImageUrl}/${movieModel.posterPath}',
                                              height: size.height*0.2,
                                              width: size.width*0.3,
                                              fit: BoxFit.fill,
                                            
                                            ),
                                          ),
                                          SizedBox(height: 10,),
                                          Text(movieModel.title, style: TextStyle(color: Colors.white),)
                                        ],
                                      ),
                                    ),
    );
  }
}