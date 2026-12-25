//
//  DragonBallModel.swift
//  DragonBallSwift
//
//  Created by Esteban Perez Castillejo on 17/7/24.
//

import Foundation

// MARK: - Modelo de todo los personajes
struct CharactersModel: Codable {
    let id: Int
    let name: String
    let genre: String
    let race: String
    let image: String
    let planet: String
    let description, biography: String
    let transformations: [Transformation]
    var affiliation: String = ""
}

// MARK: - Transformation
struct Transformation: Codable {
    let id: Int?
    let title: String?
    let image: String
    let description: String
    //    let trans: Int?
}
