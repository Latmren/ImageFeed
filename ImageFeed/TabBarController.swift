//
//  TabBarController.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 29.07.2026.
//

import UIKit

final class TabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let storyboard = UIStoryboard(name: "Main", bundle: .main)

        let imagesListViewController = storyboard.instantiateViewController(
            withIdentifier: "ImagesListViewController"
        )

        let profileViewController = ProfileViewController()
        profileViewController.tabBarItem = UITabBarItem(
            title: "",  // если подпись не нужна, оставьте пустую строку
            image: UIImage(named: "tab_profile_active"),
            selectedImage: nil
        )
        self.viewControllers = [
            imagesListViewController, profileViewController,
        ]
    }

}
