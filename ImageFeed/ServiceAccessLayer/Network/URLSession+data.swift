//
//  URLSession+data.swift.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 22.06.2026.
//
import Foundation
import Logging

private let logger = Logger(label: "URLSession")

enum NetworkError: Error {
    case httpStatusCode(Int)
    case urlRequestError(Error)
    case urlSessionError
    case invalidRequest
    case decodingError(Error)
}

extension URLSession {

    func data(
        for request: URLRequest,
        completion: @escaping (Result<Data, Error>) -> Void
    ) -> URLSessionTask {
        let fulfillCompletionOnTheMainThread: (Result<Data, Error>) -> Void = {
            result in
            DispatchQueue.main.async {
                completion(result)
            }
        }

        let task = dataTask(
            with: request,
            completionHandler: { data, response, error in
                if let data = data, let response = response,
                    let statusCode = (response as? HTTPURLResponse)?.statusCode
                {
                    if 200..<300 ~= statusCode {
                        fulfillCompletionOnTheMainThread(.success(data))
                    } else {
                        fulfillCompletionOnTheMainThread(
                            .failure(NetworkError.httpStatusCode(statusCode))
                        )
                    }
                } else if let error = error {
                    fulfillCompletionOnTheMainThread(
                        .failure(NetworkError.urlRequestError(error))
                    )
                } else {
                    fulfillCompletionOnTheMainThread(
                        .failure(NetworkError.urlSessionError)
                    )
                }
            }
        )

        return task
    }

    func objectTask<T: Decodable>(
        for request: URLRequest,
        completion: @escaping (Result<T, Error>) -> Void
    ) -> URLSessionTask {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601

        let task = data(for: request) { (result: Result<Data, Error>) in
            switch result {
            case .success(let data):
                do {
                    let decodedObject = try decoder.decode(
                        T.self,
                        from: data
                    )
                    completion(.success(decodedObject))
                } catch {
                    logger.error(
                        "Failed to decode response",
                        metadata: [
                            "error": "\(error)",
                            "path": "\(request.url?.path ?? "unknown")",
                        ]
                    )

                    completion(.failure(error))
                }
            case .failure(let error):
                logger.error(
                    "Request failed",
                    metadata: [
                        "error": "\(error)",
                        "path": "\(request.url?.path ?? "unknown")",
                    ]
                )

                completion(.failure(error))
            }
        }
        return task
    }

}
