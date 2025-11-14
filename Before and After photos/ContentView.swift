//
//  ContentView.swift
//  Before and After photos
//
//  Created by Stephane Fontaine on 2025-11-13.
//

import SwiftUI
import PhotosUI

struct ContentView: View {
    @State private var beforeImage: UIImage?
    @State private var afterImage: UIImage?
    @State private var alignedAfterImage: UIImage? // The transformed after image
    @State private var alignedBeforeImage: UIImage? // The cropped before image (if aligned)
    @State private var beforeItem: PhotosPickerItem?
    @State private var afterItem: PhotosPickerItem?
    @State private var dividerPosition: CGFloat = 0.5 // 0.0 = all before, 1.0 = all after
    @State private var isAlignmentMode: Bool = false
    @State private var alignmentInfo: AlignmentInfo? // Store alignment metadata
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let before = beforeImage, let after = afterImage {
                    if isAlignmentMode {
                        // Show alignment view
                        AlignmentView(
                            beforeImage: before,
                            afterImage: alignedAfterImage ?? after,
                            isAlignmentMode: $isAlignmentMode,
                            onAlignmentComplete: { alignedAfter, alignedBefore, info in
                                alignedAfterImage = alignedAfter
                                alignedBeforeImage = alignedBefore
                                alignmentInfo = info
                            }
                        )
                    } else {
                        // Show comparison view when both images are selected
                        ZStack(alignment: .topTrailing) {
                            BeforeAfterComparisonView(
                                beforeImage: alignedBeforeImage ?? before,
                                afterImage: alignedAfterImage ?? after,
                                alignmentInfo: alignmentInfo,
                                dividerPosition: $dividerPosition
                            )
                            .ignoresSafeArea(.all, edges: .bottom)
                            
                            // Prominent Align Photos button
                            Button {
                                isAlignmentMode = true
                            } label: {
                                HStack {
                                    Image(systemName: "arrow.left.arrow.right.circle.fill")
                                    Text("Align Photos")
                                        .fontWeight(.semibold)
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Color.blue)
                                .cornerRadius(10)
                                .shadow(radius: 4)
                            }
                            .padding(.top, 60)
                            .padding(.trailing, 16)
                        }
                    }
                } else {
                    // Show photo selection UI
                    VStack(spacing: 30) {
                        Spacer()
                        
                        Text("Before & After Photos")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Select your photos to begin comparison")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 20) {
                            // Before Photo Picker
                            PhotosPicker(selection: $beforeItem, matching: .images) {
                                HStack {
                                    Image(systemName: beforeImage != nil ? "checkmark.circle.fill" : "photo.badge.plus")
                                        .font(.title2)
                                    Text(beforeImage != nil ? "Before Photo Selected" : "Select Before Photo")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(beforeImage != nil ? Color.green.opacity(0.2) : Color.blue.opacity(0.1))
                                .foregroundColor(beforeImage != nil ? .green : .blue)
                                .cornerRadius(12)
                            }
                            
                            // After Photo Picker
                            PhotosPicker(selection: $afterItem, matching: .images) {
                                HStack {
                                    Image(systemName: afterImage != nil ? "checkmark.circle.fill" : "photo.badge.plus")
                                        .font(.title2)
                                    Text(afterImage != nil ? "After Photo Selected" : "Select After Photo")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(afterImage != nil ? Color.green.opacity(0.2) : Color.blue.opacity(0.1))
                                .foregroundColor(afterImage != nil ? .green : .blue)
                                .cornerRadius(12)
                            }
                        }
                        .padding(.horizontal)
                        
                        Spacer()
                    }
                }
            }
            .navigationTitle("Before & After")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if beforeImage != nil && afterImage != nil {
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        if !isAlignmentMode {
                            Button("Align") {
                                isAlignmentMode = true
                            }
                        }
                        
                        Button("Reset") {
                            beforeImage = nil
                            afterImage = nil
                            alignedAfterImage = nil
                            alignedBeforeImage = nil
                            alignmentInfo = nil
                            beforeItem = nil
                            afterItem = nil
                            dividerPosition = 0.5
                            isAlignmentMode = false
                        }
                    }
                } else if beforeImage != nil || afterImage != nil {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Reset") {
                            beforeImage = nil
                            afterImage = nil
                            alignedAfterImage = nil
                            alignedBeforeImage = nil
                            alignmentInfo = nil
                            beforeItem = nil
                            afterItem = nil
                            dividerPosition = 0.5
                            isAlignmentMode = false
                        }
                    }
                }
            }
        }
        .onChange(of: beforeItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    beforeImage = image
                }
            }
        }
        .onChange(of: afterItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    afterImage = image
                }
            }
        }
    }
}

struct AlignmentInfo {
    let scale: CGFloat
    let offsetX: CGFloat
    let offsetY: CGFloat
}

struct BeforeAfterComparisonView: View {
    let beforeImage: UIImage
    let afterImage: UIImage
    let alignmentInfo: AlignmentInfo?
    @Binding var dividerPosition: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let dividerX = dividerPosition * width
            let height = geometry.size.height
            
            // Calculate aspect ratios
            let beforeAspect = beforeImage.size.width / beforeImage.size.height
            let afterAspect = afterImage.size.width / afterImage.size.height
            let viewAspect = width / height
            
            // If aligned, display at same scale; otherwise use scaledToFill
            if let alignment = alignmentInfo {
                // Both images need to be displayed at the exact same scale
                // The key is to ensure the aligned features appear at the same size
                // Since the after image was transformed to match the before image at alignment points,
                // we need to display both images so that 1 pixel in the before image = same screen size
                // as 1 pixel in the transformed after image (at the aligned features)
                
                // Calculate the scale that fits the before image in the view
                let beforeAspect = beforeImage.size.width / beforeImage.size.height
                let beforeScaleX = width / beforeImage.size.width
                let beforeScaleY = height / beforeImage.size.height
                let beforeDisplayScale = min(beforeScaleX, beforeScaleY)
                
                // Calculate the scale that fits the after image in the view  
                let afterAspect = afterImage.size.width / afterImage.size.height
                let afterScaleX = width / afterImage.size.width
                let afterScaleY = height / afterImage.size.height
                let afterDisplayScale = min(afterScaleX, afterScaleY)
                
                // Use the smaller scale so both fit, ensuring aligned features match in size
                let commonDisplayScale = min(beforeDisplayScale, afterDisplayScale)
                
                // Calculate display dimensions for both images using the same scale
                let beforeDisplayWidth = beforeImage.size.width * commonDisplayScale
                let beforeDisplayHeight = beforeImage.size.height * commonDisplayScale
                let afterDisplayWidth = afterImage.size.width * commonDisplayScale
                let afterDisplayHeight = afterImage.size.height * commonDisplayScale
                
                ZStack(alignment: .center) {
                    // After image (full) - same scale as before
                    Image(uiImage: afterImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: afterDisplayWidth, height: afterDisplayHeight)
                        .clipped()
                    
                    // Before image (clipped to left of divider) - same scale
                    Image(uiImage: beforeImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: beforeDisplayWidth, height: beforeDisplayHeight)
                        .mask(
                            HStack(spacing: 0) {
                                Rectangle()
                                    .frame(width: dividerX)
                                Spacer(minLength: 0)
                            }
                        )
                        .clipped()
                }
                .frame(width: width, height: height)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let newPosition = (value.location.x / width).clamped(to: 0...1)
                            dividerPosition = newPosition
                        }
                )
            } else {
                // Not aligned - use original scaledToFill behavior
                ZStack(alignment: .leading) {
                    // After image (full)
                    Image(uiImage: afterImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: width, height: height)
                        .clipped()
                    
                    // Before image (clipped to left of divider)
                    Image(uiImage: beforeImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: width, height: height)
                        .clipped()
                        .mask(
                            HStack(spacing: 0) {
                                Rectangle()
                                    .frame(width: dividerX)
                                Spacer(minLength: 0)
                            }
                        )
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let newPosition = (value.location.x / width).clamped(to: 0...1)
                            dividerPosition = newPosition
                        }
                )
            }
        }
    }
}

extension Comparable {
    func clamped(to limits: ClosedRange<Self>) -> Self {
        return min(max(self, limits.lowerBound), limits.upperBound)
    }
}

// MARK: - Alignment Feature

struct AlignmentPoint: Identifiable {
    let id = UUID()
    var point: CGPoint
    let imageSide: ImageSide
}

enum ImageSide {
    case before
    case after
}

struct AlignmentPair: Identifiable {
    let id = UUID()
    var beforePoint: CGPoint
    var afterPoint: CGPoint
}

struct AlignmentView: View {
    let beforeImage: UIImage
    let afterImage: UIImage
    @Binding var isAlignmentMode: Bool
    let onAlignmentComplete: (UIImage, UIImage, AlignmentInfo) -> Void
    
    @State private var beforePoints: [CGPoint] = []
    @State private var afterPoints: [CGPoint] = []
    @State private var currentSide: ImageSide = .before
    @State private var selectedPointIndex: Int?
    
    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                // Instructions
                VStack(spacing: 8) {
                    Text("Tap matching features on both photos")
                        .font(.headline)
                    
                    Text(currentSide == .before ? 
                         "Select points on BEFORE photo (\(beforePoints.count) points)" :
                         "Select points on AFTER photo (\(afterPoints.count) points)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if beforePoints.count == afterPoints.count && beforePoints.count >= 2 {
                        Button {
                            alignImages()
                        } label: {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Align Photos (\(beforePoints.count) points)")
                            }
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.blue)
                            .cornerRadius(10)
                        }
                        .padding(.horizontal)
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                
                // Side-by-side image view
                HStack(spacing: 0) {
                    // Before image
                    ImagePointSelectionView(
                        image: beforeImage,
                        points: $beforePoints,
                        isActive: currentSide == .before,
                        side: .before
                    )
                    .frame(width: geometry.size.width / 2, height: geometry.size.height - 180)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { value in
                                if currentSide == .before {
                                    let normalizedPoint = CGPoint(
                                        x: value.location.x / (geometry.size.width / 2),
                                        y: value.location.y / (geometry.size.height - 180)
                                    )
                                    addPoint(normalizedPoint, side: .before)
                                }
                            }
                    )
                    .overlay(
                        Rectangle()
                            .stroke(currentSide == .before ? Color.blue : Color.gray.opacity(0.3), lineWidth: currentSide == .before ? 3 : 1)
                    )
                    
                    // After image
                    ImagePointSelectionView(
                        image: afterImage,
                        points: $afterPoints,
                        isActive: currentSide == .after,
                        side: .after
                    )
                    .frame(width: geometry.size.width / 2, height: geometry.size.height - 180)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { value in
                                if currentSide == .after {
                                    let normalizedPoint = CGPoint(
                                        x: value.location.x / (geometry.size.width / 2),
                                        y: value.location.y / (geometry.size.height - 180)
                                    )
                                    addPoint(normalizedPoint, side: .after)
                                }
                            }
                    )
                    .overlay(
                        Rectangle()
                            .stroke(currentSide == .after ? Color.blue : Color.gray.opacity(0.3), lineWidth: currentSide == .after ? 3 : 1)
                    )
                }
                
                // Controls
                HStack {
                    Button("Clear All") {
                        beforePoints.removeAll()
                        afterPoints.removeAll()
                        currentSide = .before
                    }
                    .disabled(beforePoints.isEmpty && afterPoints.isEmpty)
                    
                    Spacer()
                }
                .padding()
                .background(Color(.systemBackground))
            }
        }
        .onChange(of: beforePoints.count) { count in
            if count > afterPoints.count {
                currentSide = .after
            } else if count == afterPoints.count && count > 0 {
                // Ask if they want to add more or align
                if count >= 2 {
                    // Can align now
                } else {
                    currentSide = .before
                }
            }
        }
        .onChange(of: afterPoints.count) { count in
            if count == beforePoints.count && count < 4 {
                // Suggest adding more points or allow alignment if >= 2
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    if count < 4 {
                        currentSide = .before
                    }
                }
            }
        }
    }
    
    private func addPoint(_ location: CGPoint, side: ImageSide) {
        if side == .before {
            beforePoints.append(location)
        } else {
            if afterPoints.count < beforePoints.count {
                afterPoints.append(location)
            }
        }
    }
    
    private func alignImages() {
        guard beforePoints.count == afterPoints.count, beforePoints.count >= 2 else {
            return
        }
        
        // Calculate transformation to align after image to before image
        let result = calculateAlignment(
            beforeImage: beforeImage,
            afterImage: afterImage,
            beforePoints: beforePoints,
            afterPoints: afterPoints
        )
        
        if let (alignedAfter, alignedBefore, info) = result {
            onAlignmentComplete(alignedAfter, alignedBefore, info)
            isAlignmentMode = false
        }
    }
    
    private func calculateAlignment(beforeImage: UIImage, afterImage: UIImage, beforePoints: [CGPoint], afterPoints: [CGPoint]) -> (UIImage, UIImage, AlignmentInfo)? {
        guard beforePoints.count == afterPoints.count, beforePoints.count >= 2 else {
            return nil
        }
        
        let beforeSize = beforeImage.size
        let afterSize = afterImage.size
        
        // Convert normalized points to image coordinates
        let beforeImagePoints = beforePoints.map { CGPoint(x: $0.x * beforeSize.width, y: $0.y * beforeSize.height) }
        let afterImagePoints = afterPoints.map { CGPoint(x: $0.x * afterSize.width, y: $0.y * afterSize.height) }
        
        // Calculate centroids
        let beforeCentroid = calculateCentroid(beforeImagePoints)
        let afterCentroid = calculateCentroid(afterImagePoints)
        
        // Calculate scale and rotation
        var totalRotation: CGFloat = 0
        var totalScale: CGFloat = 0
        var count = 0
        
        for i in 0..<min(beforeImagePoints.count, afterImagePoints.count) {
            let beforeVec = CGPoint(
                x: beforeImagePoints[i].x - beforeCentroid.x,
                y: beforeImagePoints[i].y - beforeCentroid.y
            )
            let afterVec = CGPoint(
                x: afterImagePoints[i].x - afterCentroid.x,
                y: afterImagePoints[i].y - afterCentroid.y
            )
            
            let beforeLength = sqrt(beforeVec.x * beforeVec.x + beforeVec.y * beforeVec.y)
            let afterLength = sqrt(afterVec.x * afterVec.x + afterVec.y * afterVec.y)
            
            if beforeLength > 1 && afterLength > 1 {
                let beforeAngle = atan2(beforeVec.y, beforeVec.x)
                let afterAngle = atan2(afterVec.y, afterVec.x)
                totalRotation += beforeAngle - afterAngle // Rotate after to match before
                totalScale += beforeLength / afterLength // Scale after to match before
                count += 1
            }
        }
        
        guard count > 0 else { return nil }
        
        let rotation = totalRotation / CGFloat(count)
        let scale = totalScale / CGFloat(count)
        
        // Calculate translation: move after centroid to before centroid after rotation/scale
        let cosR = cos(rotation)
        let sinR = sin(rotation)
        let rotatedAfterCentroid = CGPoint(
            x: afterCentroid.x * cosR * scale - afterCentroid.y * sinR * scale,
            y: afterCentroid.x * sinR * scale + afterCentroid.y * cosR * scale
        )
        let translation = CGPoint(
            x: beforeCentroid.x - rotatedAfterCentroid.x,
            y: beforeCentroid.y - rotatedAfterCentroid.y
        )
        
        // Transform after image
        var transform = CGAffineTransform.identity
        transform = transform.translatedBy(x: -afterCentroid.x, y: -afterCentroid.y)
        transform = transform.rotated(by: rotation)
        transform = transform.scaledBy(x: scale, y: scale)
        transform = transform.translatedBy(x: beforeCentroid.x, y: beforeCentroid.y)
        transform = transform.translatedBy(x: translation.x, y: translation.y)
        
        guard let transformedAfter = applyTransform(to: afterImage, transform: transform) else {
            return nil
        }
        
        // Calculate the offset needed to align the images
        // The transform already aligns them, but we need to calculate the display offset
        // Store alignment info with the calculated scale and offset
        // The scale is the factor we used to match the after image to the before image
        let alignmentInfo = AlignmentInfo(
            scale: scale, // Store the scale factor used during alignment
            offsetX: translation.x,
            offsetY: translation.y
        )
        
        // Return the transformed after image and original before image
        // We'll handle sizing/alignment in the display view
        return (transformedAfter, beforeImage, alignmentInfo)
    }
    
    private func cropImage(_ image: UIImage, to rect: CGRect) -> UIImage {
        guard let cgImage = image.cgImage,
              let croppedCGImage = cgImage.cropping(to: rect) else {
            return image
        }
        return UIImage(cgImage: croppedCGImage, scale: image.scale, orientation: image.imageOrientation)
    }
    
    private func applyAffineTransform(to image: UIImage, sourcePoints: [CGPoint], targetPoints: [CGPoint]) -> UIImage? {
        guard sourcePoints.count >= 2, targetPoints.count >= 2 else { return nil }
        
        let size = image.size
        
        // Convert normalized points (0-1) to image coordinates
        let imageSourcePoints = sourcePoints.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
        let imageTargetPoints = targetPoints.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
        
        // Use centroid for better alignment with multiple points
        let sourceCentroid = calculateCentroid(imageSourcePoints)
        let targetCentroid = calculateCentroid(imageTargetPoints)
        
        // Calculate average rotation and scale from all point pairs
        var totalRotation: CGFloat = 0
        var totalScale: CGFloat = 0
        var count = 0
        
        for i in 0..<min(imageSourcePoints.count, imageTargetPoints.count) {
            let srcVec = CGPoint(
                x: imageSourcePoints[i].x - sourceCentroid.x,
                y: imageSourcePoints[i].y - sourceCentroid.y
            )
            let dstVec = CGPoint(
                x: imageTargetPoints[i].x - targetCentroid.x,
                y: imageTargetPoints[i].y - targetCentroid.y
            )
            
            let srcLength = sqrt(srcVec.x * srcVec.x + srcVec.y * srcVec.y)
            let dstLength = sqrt(dstVec.x * dstVec.x + dstVec.y * dstVec.y)
            
            if srcLength > 1 { // Only use non-zero length vectors
                let srcAngle = atan2(srcVec.y, srcVec.x)
                let dstAngle = atan2(dstVec.y, dstVec.x)
                totalRotation += dstAngle - srcAngle
                totalScale += dstLength / srcLength
                count += 1
            }
        }
        
        guard count > 0 else { return nil }
        
        let rotation = totalRotation / CGFloat(count)
        let scale = totalScale / CGFloat(count)
        
        // Create transform: Translate to origin, rotate, scale, then translate to target
        var transform = CGAffineTransform.identity
        transform = transform.translatedBy(x: -sourceCentroid.x, y: -sourceCentroid.y)
        transform = transform.rotated(by: rotation)
        transform = transform.scaledBy(x: scale, y: scale)
        transform = transform.translatedBy(x: targetCentroid.x, y: targetCentroid.y)
        
        // Apply transform using Core Graphics
        return applyTransform(to: image, transform: transform)
    }
    
    private func calculateCentroid(_ points: [CGPoint]) -> CGPoint {
        guard !points.isEmpty else { return .zero }
        let sum = points.reduce(CGPoint.zero) { CGPoint(x: $0.x + $1.x, y: $0.y + $1.y) }
        return CGPoint(x: sum.x / CGFloat(points.count), y: sum.y / CGFloat(points.count))
    }
    
    private func applyPerspectiveTransform(to image: UIImage, sourcePoints: [CGPoint], targetPoints: [CGPoint]) -> UIImage? {
        guard sourcePoints.count >= 3, targetPoints.count >= 3 else {
            // Fallback to affine if less than 3 points
            return applyAffineTransform(to: image, sourcePoints: sourcePoints, targetPoints: targetPoints)
        }
        
        // For perspective transform, we'll use Core Image or calculate a homography
        // Simplified: use first 3-4 points to calculate a projective transform
        let pointsToUse = min(sourcePoints.count, 4)
        let srcPts = Array(sourcePoints.prefix(pointsToUse))
        let dstPts = Array(targetPoints.prefix(pointsToUse))
        
        // Calculate transformation matrix using least squares or direct calculation
        // For 4 points, we can calculate a perspective transform matrix
        if pointsToUse == 4 {
            return applyHomographyTransform(to: image, sourcePoints: srcPts, targetPoints: dstPts)
        } else {
            // For 3 points, use affine transform
            return applyAffineTransform(to: image, sourcePoints: srcPts, targetPoints: dstPts)
        }
    }
    
    private func applyHomographyTransform(to image: UIImage, sourcePoints: [CGPoint], targetPoints: [CGPoint]) -> UIImage? {
        // This is a simplified version - a full homography would require solving a system of equations
        // For now, we'll use an affine approximation with the 4 points
        return applyAffineTransform(to: image, sourcePoints: sourcePoints, targetPoints: targetPoints)
    }
    
    private func applyTransform(to image: UIImage, transform: CGAffineTransform) -> UIImage? {
        let size = image.size
        let imageScale = image.scale
        
        // Calculate bounds after transformation
        let corners = [
            CGPoint(x: 0, y: 0),
            CGPoint(x: size.width, y: 0),
            CGPoint(x: 0, y: size.height),
            CGPoint(x: size.width, y: size.height)
        ]
        
        let transformedCorners = corners.map { point in
            point.applying(transform)
        }
        
        let minX = transformedCorners.map { $0.x }.min() ?? 0
        let maxX = transformedCorners.map { $0.x }.max() ?? size.width
        let minY = transformedCorners.map { $0.y }.min() ?? 0
        let maxY = transformedCorners.map { $0.y }.max() ?? size.height
        
        // Calculate the actual size needed for the transformed image
        let transformedWidth = maxX - minX
        let transformedHeight = maxY - minY
        
        // Use the original image size as a minimum to avoid creating overly large images
        let outputWidth = max(transformedWidth, size.width)
        let outputHeight = max(transformedHeight, size.height)
        
        let outputSize = CGSize(width: outputWidth, height: outputHeight)
        
        // Create image context
        UIGraphicsBeginImageContextWithOptions(outputSize, false, imageScale)
        defer { UIGraphicsEndImageContext() }
        
        guard let context = UIGraphicsGetCurrentContext() else { return nil }
        
        // Apply the transform, accounting for the translation of the bounding box
        context.translateBy(x: -minX, y: -minY)
        context.concatenate(transform)
        
        // Draw the image
        image.draw(in: CGRect(origin: .zero, size: size))
        
        guard let resultImage = UIGraphicsGetImageFromCurrentImageContext() else {
            return nil
        }
        
        return resultImage
    }
}

struct ImagePointSelectionView: View {
    let image: UIImage
    @Binding var points: [CGPoint]
    let isActive: Bool
    let side: ImageSide
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                
                // Draw points
                ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                    ZStack {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 24, height: 24)
                        
                        Text("\(index + 1)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                    }
                    .position(
                        x: point.x * geometry.size.width,
                        y: point.y * geometry.size.height
                    )
                }
                
                // Draw connecting lines for pairs
                if side == .after {
                    ForEach(Array(points.indices), id: \.self) { index in
                        if index < points.count {
                            Circle()
                                .stroke(Color.green, lineWidth: 2)
                                .frame(width: 30, height: 30)
                                .position(
                                    x: points[index].x * geometry.size.width,
                                    y: points[index].y * geometry.size.height
                                )
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
